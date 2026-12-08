import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/app_settings.dart';
import '../models/budget_model.dart';
import '../models/expense_category.dart';
import '../models/recurring_bill_model.dart';
import '../models/transaction_model.dart';
import 'finance_repository.dart';

class FirestoreFinanceRepository implements FinanceRepository {
  FirestoreFinanceRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No authenticated Firebase user');
    }
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection(FirestoreKeys.usersCollection).doc(uid);

  CollectionReference<Map<String, dynamic>> _txCol(String uid) =>
      _userDoc(uid).collection(FirestoreKeys.transactionsSubcollection);

  CollectionReference<Map<String, dynamic>> _budgetCol(String uid) =>
      _userDoc(uid).collection(FirestoreKeys.budgetsSubcollection);

  CollectionReference<Map<String, dynamic>> _billCol(String uid) =>
      _userDoc(uid).collection(FirestoreKeys.recurringBillsSubcollection);

  DocumentReference<Map<String, dynamic>> _settingsDoc(String uid) =>
      _userDoc(uid)
          .collection(FirestoreKeys.settingsSubcollection)
          .doc(FirestoreKeys.preferencesDoc);

  String? _initializedUid;
  Future<void>? _initFuture;
  Future<void> _userSyncQueue = Future<void>.value();

  static const Set<String> _allowedUserProfileKeys = {
    FirestoreKeys.uid,
    FirestoreKeys.email,
    FirestoreKeys.displayName,
    FirestoreKeys.authProvider,
    FirestoreKeys.isAnonymous,
    FirestoreKeys.createdAt,
    FirestoreKeys.lastLoginAt,
    FirestoreKeys.updatedAt,
  };

  Future<T> _runSerializedUserSync<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _userSyncQueue = _userSyncQueue.catchError((_) {}).then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<void> initializeUserWorkspaceIfNeeded(String uid) {
    if (_initializedUid == uid && _initFuture != null) {
      return _initFuture!;
    }
    _initializedUid = uid;
    _initFuture = _runSerializedUserSync(() => _runWorkspaceInit(uid))
        .catchError((Object error) {
      if (_initializedUid == uid) {
        _initFuture = null;
      }
      throw error;
    });
    return _initFuture!;
  }

  Future<void> _initializeWorkspaceSafely(String uid) async {
    try {
      await initializeUserWorkspaceIfNeeded(uid);
    } catch (e) {
      debugPrint('Background workspace initialization deferred: $e');
    }
  }

  Future<void> _runWorkspaceInit(String uid) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) return;

    final userRef = _userDoc(uid);
    DocumentSnapshot<Map<String, dynamic>>? snapshot;

    try {
      final cached = await userRef.get(const GetOptions(source: Source.cache));
      if (cached.exists) {
        snapshot = cached;
      }
    } catch (_) {
      // Cache miss is expected on first launch.
    }

    if (snapshot == null) {
      try {
        snapshot = await userRef.get().timeout(const Duration(seconds: 4));
      } on FirebaseException catch (e) {
        if (e.code == 'unavailable') {
          _initFuture = null;
          return;
        }
        rethrow;
      } on TimeoutException {
        _initFuture = null;
        return;
      }
    }

    final email = (user.email ?? '').trim().toLowerCase();
    final displayName = _clampDisplayName(user.displayName ?? '');
    final isAnonymous = user.isAnonymous;
    final authProvider = isAnonymous
        ? FirestoreKeys.providerAnonymous
        : FirestoreKeys.providerPassword;

    if (snapshot.exists) {
      final existing = snapshot.data() ?? const <String, dynamic>{};
      final extraKeys = existing.keys
          .where((k) => !_allowedUserProfileKeys.contains(k))
          .toList();
      final hasCompleteProfile = extraKeys.isEmpty &&
          _allowedUserProfileKeys.every(existing.containsKey);
      if (!hasCompleteProfile) {
        final existingName =
            (existing[FirestoreKeys.displayName] as String? ?? '').trim();
        await userRef.update({
          if (!existing.containsKey(FirestoreKeys.uid)) FirestoreKeys.uid: uid,
          if (!existing.containsKey(FirestoreKeys.createdAt))
            FirestoreKeys.createdAt: FieldValue.serverTimestamp(),
          FirestoreKeys.email: email,
          FirestoreKeys.displayName: displayName.isNotEmpty
              ? displayName
              : _clampDisplayName(existingName),
          FirestoreKeys.authProvider: authProvider,
          FirestoreKeys.isAnonymous: isAnonymous,
          for (final key in extraKeys) key: FieldValue.delete(),
          FirestoreKeys.lastLoginAt: FieldValue.serverTimestamp(),
          FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
        });
      }
      return;
    }

    final batch = _firestore.batch();
    batch.set(userRef, {
      FirestoreKeys.uid: uid,
      FirestoreKeys.email: email,
      FirestoreKeys.displayName: displayName,
      FirestoreKeys.authProvider: authProvider,
      FirestoreKeys.isAnonymous: isAnonymous,
      FirestoreKeys.createdAt: FieldValue.serverTimestamp(),
      FirestoreKeys.lastLoginAt: FieldValue.serverTimestamp(),
      FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
    });

    batch.set(_settingsDoc(uid), {
      FirestoreKeys.uid: uid,
      FirestoreKeys.themeMode: ThemeMode.system.name,
      FirestoreKeys.currencyCode: 'USD',
      FirestoreKeys.monthlyBudgetGoal: 2500.0,
      FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> syncUserProfile(
    User user, {
    String? displayNameOverride,
  }) {
    return _runSerializedUserSync(() async {
      final userRef = _userDoc(user.uid);
      final snapshot = await userRef.get();
      final email = (user.email ?? '').trim().toLowerCase();
      final requestedName =
          _clampDisplayName(displayNameOverride ?? user.displayName ?? '');
      final authProvider = user.isAnonymous
          ? FirestoreKeys.providerAnonymous
          : FirestoreKeys.providerPassword;

      if (!snapshot.exists) {
        final batch = _firestore.batch();
        batch.set(userRef, {
          FirestoreKeys.uid: user.uid,
          FirestoreKeys.email: email,
          FirestoreKeys.displayName: requestedName,
          FirestoreKeys.authProvider: authProvider,
          FirestoreKeys.isAnonymous: user.isAnonymous,
          FirestoreKeys.createdAt: FieldValue.serverTimestamp(),
          FirestoreKeys.lastLoginAt: FieldValue.serverTimestamp(),
          FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
        });
        batch.set(_settingsDoc(user.uid), {
          FirestoreKeys.uid: user.uid,
          FirestoreKeys.themeMode: ThemeMode.system.name,
          FirestoreKeys.currencyCode: 'USD',
          FirestoreKeys.monthlyBudgetGoal: 2500.0,
          FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
        });
        await batch.commit();
        _initializedUid = user.uid;
        _initFuture = Future<void>.value();
        return;
      }

      final existing = snapshot.data() ?? const <String, dynamic>{};
      final extraKeys = existing.keys
          .where((k) => !_allowedUserProfileKeys.contains(k))
          .toList();
      final existingName = _clampDisplayName(
        existing[FirestoreKeys.displayName] as String? ?? '',
      );
      final resolvedName =
          requestedName.isNotEmpty ? requestedName : existingName;

      await userRef.update({
        if (!existing.containsKey(FirestoreKeys.uid))
          FirestoreKeys.uid: user.uid,
        if (!existing.containsKey(FirestoreKeys.createdAt))
          FirestoreKeys.createdAt: FieldValue.serverTimestamp(),
        FirestoreKeys.email: email,
        FirestoreKeys.displayName: resolvedName,
        FirestoreKeys.authProvider: authProvider,
        FirestoreKeys.isAnonymous: user.isAnonymous,
        for (final key in extraKeys) key: FieldValue.delete(),
        FirestoreKeys.lastLoginAt: FieldValue.serverTimestamp(),
        FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
      });
      _initializedUid = user.uid;
      _initFuture = Future<void>.value();
    });
  }

  String _clampDisplayName(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= 60) return trimmed;
    return trimmed.substring(0, 60);
  }

  Stream<User?> _authUidChanges() {
    var isFirst = true;
    String? lastUid;
    return _auth.authStateChanges().where((user) {
      final uid = user?.uid;
      if (isFirst || uid != lastUid) {
        isFirst = false;
        lastUid = uid;
        return true;
      }
      return false;
    });
  }

  @override
  Stream<List<TransactionModel>> watchTransactions() {
    return _authUidChanges().asyncExpand((user) {
      if (user == null) return Stream.value(const []);
      unawaited(_initializeWorkspaceSafely(user.uid));
      return _txCol(user.uid)
          .orderBy(FirestoreKeys.date, descending: true)
          .snapshots()
          .map((snap) => snap.docs.map(_txFromDoc).toList());
    });
  }

  @override
  Stream<List<BudgetModel>> watchBudgets() {
    return _authUidChanges().asyncExpand((user) {
      if (user == null) return Stream.value(const []);
      unawaited(_initializeWorkspaceSafely(user.uid));
      return _budgetCol(user.uid)
          .snapshots()
          .map((snap) => snap.docs.map(_budgetFromDoc).toList());
    });
  }

  @override
  Stream<List<RecurringBillModel>> watchRecurringBills() {
    return _authUidChanges().asyncExpand((user) {
      if (user == null) return Stream.value(const []);
      unawaited(_initializeWorkspaceSafely(user.uid));
      return _billCol(user.uid)
          .orderBy(FirestoreKeys.nextDueDate)
          .snapshots()
          .map((snap) => snap.docs.map(_billFromDoc).toList());
    });
  }

  @override
  Stream<AppSettings> watchSettings() {
    return _authUidChanges().asyncExpand((user) {
      if (user == null) return Stream.value(const AppSettings());
      unawaited(_initializeWorkspaceSafely(user.uid));
      return _settingsDoc(user.uid).snapshots().map((doc) {
        if (!doc.exists || doc.data() == null) {
          return const AppSettings();
        }
        return AppSettings.fromJson(doc.data()!);
      });
    });
  }

  @override
  Future<void> addTransaction(TransactionModel transaction) async {
    final uid = _uid;
    await initializeUserWorkspaceIfNeeded(uid);
    await _txCol(uid)
        .doc(transaction.id)
        .set(_txToCreateMap(uid, transaction));
  }

  @override
  Future<void> updateTransaction(TransactionModel transaction) async {
    final uid = _uid;
    await initializeUserWorkspaceIfNeeded(uid);
    await _txCol(uid).doc(transaction.id).update({
      FirestoreKeys.title: transaction.title,
      FirestoreKeys.amount: transaction.amount,
      FirestoreKeys.type: transaction.type.name,
      FirestoreKeys.category: transaction.category.name,
      FirestoreKeys.date: Timestamp.fromDate(transaction.date),
      FirestoreKeys.paymentMethod: transaction.paymentMethod.name,
      FirestoreKeys.note: transaction.note,
      FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final uid = _uid;
    await _txCol(uid).doc(id).delete();
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    final uid = _uid;
    await initializeUserWorkspaceIfNeeded(uid);

    final existing = await _budgetCol(uid)
        .where(FirestoreKeys.category, isEqualTo: budget.category.name)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      await existing.docs.first.reference.update({
        FirestoreKeys.category: budget.category.name,
        FirestoreKeys.monthlyLimit: budget.monthlyLimit,
        FirestoreKeys.alertThreshold: budget.alertThreshold,
        FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
      });
    } else {
      await _budgetCol(uid)
          .doc(budget.id)
          .set(_budgetToCreateMap(uid, budget));
    }
  }

  @override
  Future<void> removeBudget(String id) async {
    final uid = _uid;
    await _budgetCol(uid).doc(id).delete();
  }

  @override
  Future<void> upsertRecurringBill(RecurringBillModel bill) async {
    final uid = _uid;
    await initializeUserWorkspaceIfNeeded(uid);

    final docRef = _billCol(uid).doc(bill.id);
    final existing = await docRef.get();
    final payload = _billToMap(uid, bill);

    if (existing.exists) {
      payload.remove(FirestoreKeys.id);
      payload.remove(FirestoreKeys.uid);
      payload.remove(FirestoreKeys.createdAt);
      await docRef.update(payload);
    } else {
      await docRef.set(payload);
    }
  }

  @override
  Future<void> removeRecurringBill(String id) async {
    final uid = _uid;
    await _billCol(uid).doc(id).delete();
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    final uid = _uid;
    await initializeUserWorkspaceIfNeeded(uid);
    await _settingsDoc(uid).set({
      FirestoreKeys.uid: uid,
      FirestoreKeys.themeMode: settings.themeMode.name,
      FirestoreKeys.currencyCode: settings.currencyCode,
      FirestoreKeys.monthlyBudgetGoal: settings.monthlyBudgetGoal,
      FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> clearAllData() async {
    final uid = _uid;
    final txSnap = await _txCol(uid).get();
    final budgetSnap = await _budgetCol(uid).get();
    final billSnap = await _billCol(uid).get();

    final refs = <DocumentReference<Map<String, dynamic>>>[
      for (final doc in txSnap.docs) doc.reference,
      for (final doc in budgetSnap.docs) doc.reference,
      for (final doc in billSnap.docs) doc.reference,
    ];
    await _commitDeletesInChunks(refs);
  }

  Future<void> deleteUserWorkspace(String uid) async {
    final txSnap = await _txCol(uid).get();
    final budgetSnap = await _budgetCol(uid).get();
    final billSnap = await _billCol(uid).get();

    final refs = <DocumentReference<Map<String, dynamic>>>[
      for (final doc in txSnap.docs) doc.reference,
      for (final doc in budgetSnap.docs) doc.reference,
      for (final doc in billSnap.docs) doc.reference,
      _settingsDoc(uid),
      _userDoc(uid),
    ];
    await _commitDeletesInChunks(refs);
    if (_initializedUid == uid) {
      _initializedUid = null;
      _initFuture = null;
    }
  }

  Future<void> _commitDeletesInChunks(
    List<DocumentReference<Map<String, dynamic>>> refs,
  ) async {
    const chunkSize = 450;
    for (var i = 0; i < refs.length; i += chunkSize) {
      final end = (i + chunkSize < refs.length) ? i + chunkSize : refs.length;
      final batch = _firestore.batch();
      for (final ref in refs.sublist(i, end)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  Map<String, dynamic> _txToCreateMap(String uid, TransactionModel tx) {
    return {
      FirestoreKeys.id: tx.id,
      FirestoreKeys.uid: uid,
      FirestoreKeys.title: tx.title,
      FirestoreKeys.amount: tx.amount,
      FirestoreKeys.type: tx.type.name,
      FirestoreKeys.category: tx.category.name,
      FirestoreKeys.date: Timestamp.fromDate(tx.date),
      FirestoreKeys.paymentMethod: tx.paymentMethod.name,
      FirestoreKeys.note: tx.note,
      FirestoreKeys.createdAt: FieldValue.serverTimestamp(),
      FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> _budgetToCreateMap(String uid, BudgetModel budget) {
    return {
      FirestoreKeys.id: budget.id,
      FirestoreKeys.uid: uid,
      FirestoreKeys.category: budget.category.name,
      FirestoreKeys.monthlyLimit: budget.monthlyLimit,
      FirestoreKeys.alertThreshold: budget.alertThreshold,
      FirestoreKeys.createdAt: FieldValue.serverTimestamp(),
      FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
    };
  }

  TransactionModel _txFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawDate = data[FirestoreKeys.date];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : DateTime.tryParse(rawDate?.toString() ?? '') ?? DateTime.now();

    final typeName = data[FirestoreKeys.type] as String?;
    final type = typeName == TransactionType.income.name
        ? TransactionType.income
        : TransactionType.expense;

    return TransactionModel(
      id: data[FirestoreKeys.id] as String? ?? doc.id,
      title: data[FirestoreKeys.title] as String? ?? '',
      amount: (data[FirestoreKeys.amount] as num?)?.toDouble() ?? 0.0,
      type: type,
      category: ExpenseCategory.fromName(data[FirestoreKeys.category] as String?),
      date: date,
      paymentMethod:
          PaymentMethod.fromName(data[FirestoreKeys.paymentMethod] as String?),
      note: data[FirestoreKeys.note] as String? ?? '',
    );
  }

  BudgetModel _budgetFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return BudgetModel(
      id: data[FirestoreKeys.id] as String? ?? doc.id,
      category: ExpenseCategory.fromName(data[FirestoreKeys.category] as String?),
      monthlyLimit:
          (data[FirestoreKeys.monthlyLimit] as num?)?.toDouble() ?? 0.0,
      alertThreshold:
          (data[FirestoreKeys.alertThreshold] as num?)?.toDouble() ?? 0.8,
    );
  }

  Map<String, dynamic> _billToMap(String uid, RecurringBillModel bill) {
    return {
      FirestoreKeys.id: bill.id,
      FirestoreKeys.uid: uid,
      FirestoreKeys.title: bill.title,
      FirestoreKeys.amount: bill.amount,
      FirestoreKeys.kind: bill.kind.name,
      FirestoreKeys.category: bill.category.name,
      FirestoreKeys.paymentMethod: bill.paymentMethod.name,
      FirestoreKeys.cycle: bill.cycle.name,
      FirestoreKeys.nextDueDate: Timestamp.fromDate(bill.nextDueDate),
      FirestoreKeys.reminderDaysBefore: bill.reminderDaysBefore,
      FirestoreKeys.autoTrack: bill.autoTrack,
      FirestoreKeys.remindersEnabled: bill.remindersEnabled,
      FirestoreKeys.isActive: bill.isActive,
      FirestoreKeys.lastPaidDate: bill.lastPaidDate != null
          ? Timestamp.fromDate(bill.lastPaidDate!)
          : null,
      FirestoreKeys.note: bill.note,
      FirestoreKeys.createdAt: FieldValue.serverTimestamp(),
      FirestoreKeys.updatedAt: FieldValue.serverTimestamp(),
    };
  }

  RecurringBillModel _billFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawDue = data[FirestoreKeys.nextDueDate];
    final nextDue = rawDue is Timestamp
        ? rawDue.toDate()
        : DateTime.tryParse(rawDue?.toString() ?? '') ?? DateTime.now();

    final rawPaid = data[FirestoreKeys.lastPaidDate];
    final lastPaid = rawPaid is Timestamp
        ? rawPaid.toDate()
        : (rawPaid != null ? DateTime.tryParse(rawPaid.toString()) : null);

    return RecurringBillModel(
      id: data[FirestoreKeys.id] as String? ?? doc.id,
      title: data[FirestoreKeys.title] as String? ?? '',
      amount: (data[FirestoreKeys.amount] as num?)?.toDouble() ?? 0.0,
      kind: RecurringBillKind.fromName(data[FirestoreKeys.kind] as String?),
      category: ExpenseCategory.fromName(data[FirestoreKeys.category] as String?),
      paymentMethod:
          PaymentMethod.fromName(data[FirestoreKeys.paymentMethod] as String?),
      cycle: BillingCycle.fromName(data[FirestoreKeys.cycle] as String?),
      nextDueDate: nextDue,
      reminderDaysBefore:
          (data[FirestoreKeys.reminderDaysBefore] as num?)?.toInt() ?? 3,
      autoTrack: data[FirestoreKeys.autoTrack] as bool? ?? true,
      remindersEnabled: data[FirestoreKeys.remindersEnabled] as bool? ?? true,
      isActive: data[FirestoreKeys.isActive] as bool? ?? true,
      lastPaidDate: lastPaid,
      note: data[FirestoreKeys.note] as String? ?? '',
    );
  }
}
