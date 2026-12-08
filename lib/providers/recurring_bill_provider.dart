import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/expense_category.dart';
import '../models/recurring_bill_model.dart';
import '../models/transaction_model.dart';
import '../services/finance_repository.dart';
import '../services/notification_service.dart';

enum RecurringBillFilter {
  all,
  rentAndBills,
  subscriptions,
  recurring,
  dueSoon,
}

typedef RecordBillTransaction = Future<void> Function(TransactionModel tx);

class RecurringBillProvider extends ChangeNotifier {
  RecurringBillProvider(
    this._repository, {
    this.notificationScheduler,
  });

  final FinanceRepository _repository;
  final BillNotificationScheduler? notificationScheduler;
  StreamSubscription<List<RecurringBillModel>>? _subscription;

  List<RecurringBillModel> _bills = [];
  bool _isLoading = true;
  bool _isAutoProcessing = false;
  String _currencyCode = 'USD';

  void updateCurrencyCode(String currencyCode) {
    if (_currencyCode == currencyCode) return;
    _currencyCode = currencyCode;
    unawaited(
      notificationScheduler?.syncBillReminders(
        _bills,
        currencyCode: _currencyCode,
      ),
    );
  }

  Future<bool> requestNotificationPermission() async {
    return await notificationScheduler?.requestPermissions() ?? false;
  }

  Future<void> sendTestNotification() async {
    await notificationScheduler?.showTestNotification();
  }

  List<RecurringBillModel> get bills => List.unmodifiable(_bills);
  bool get isLoading => _isLoading;

  List<RecurringBillModel> get activeBills =>
      _bills.where((b) => b.isActive).toList();

  double get monthlyRecurringTotal =>
      _bills.fold(0.0, (sum, item) => sum + item.monthlyEquivalent);

  List<RecurringBillModel> dueReminders([DateTime? referenceNow]) {
    final now = referenceNow ?? DateTime.now();
    return _bills.where((b) => b.shouldRemind(now)).toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  }

  List<RecurringBillModel> filteredBills(
    RecurringBillFilter filter, [
    DateTime? referenceNow,
  ]) {
    final now = referenceNow ?? DateTime.now();
    return _bills.where((bill) {
      switch (filter) {
        case RecurringBillFilter.all:
          return true;
        case RecurringBillFilter.rentAndBills:
          return bill.kind == RecurringBillKind.rent ||
              bill.kind == RecurringBillKind.electricity ||
              bill.kind == RecurringBillKind.internet;
        case RecurringBillFilter.subscriptions:
          return bill.kind == RecurringBillKind.subscription;
        case RecurringBillFilter.recurring:
          return bill.kind == RecurringBillKind.recurringExpense;
        case RecurringBillFilter.dueSoon:
          return bill.shouldRemind(now);
      }
    }).toList();
  }

  Future<void> load({bool showLoader = true}) async {
    if (showLoader) {
      _isLoading = true;
      notifyListeners();
    }

    final previousSubscription = _subscription;
    _subscription = null;
    unawaited(previousSubscription?.cancel());
    final completer = Completer<void>();

    _subscription = _repository.watchRecurringBills().listen(
      (items) {
        _bills = [...items]
          ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
        _isLoading = false;
        notifyListeners();
        unawaited(
          notificationScheduler?.syncBillReminders(
            _bills,
            currencyCode: _currencyCode,
          ),
        );
        if (!completer.isCompleted) completer.complete();
      },
      onError: (Object error) {
        debugPrint('Recurring bills sync error: $error');
        _isLoading = false;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
    );

    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {},
    );
  }

  Future<void> refresh() => load(showLoader: false);

  Future<void> upsertBill(RecurringBillModel bill) async {
    final previous = _bills;
    final idx = _bills.indexWhere((b) => b.id == bill.id);
    final updatedList = [..._bills];
    if (idx >= 0) {
      updatedList[idx] = bill;
    } else {
      updatedList.add(bill);
    }
    updatedList.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    _bills = updatedList;
    notifyListeners();

    try {
      await _repository.upsertRecurringBill(bill);
      if (bill.isActive && bill.remindersEnabled) {
        unawaited(() async {
          await notificationScheduler?.requestPermissions();
          await notificationScheduler?.notifyBillSaved(
            bill,
            currencyCode: _currencyCode,
          );
        }());
      } else {
        unawaited(notificationScheduler?.cancelBillReminder(bill.id));
      }
    } catch (_) {
      _bills = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeBill(String id) async {
    final previous = _bills;
    _bills = _bills.where((b) => b.id != id).toList();
    notifyListeners();
    try {
      await _repository.removeRecurringBill(id);
      unawaited(notificationScheduler?.cancelBillReminder(id));
    } catch (_) {
      _bills = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> toggleActive(RecurringBillModel bill) {
    return upsertBill(bill.copyWith(isActive: !bill.isActive));
  }

  Future<void> markAsPaid(
    RecurringBillModel bill, {
    required RecordBillTransaction recordTransaction,
    DateTime? referenceNow,
  }) async {
    final now = referenceNow ?? DateTime.now();
    final tx = _buildTransactionForBill(bill, paidAt: now);
    await recordTransaction(tx);

    final updated = bill.copyWith(
      lastPaidDate: now,
      nextDueDate: bill.cycle.nextDate(bill.nextDueDate),
    );
    await upsertBill(updated);
  }

  Future<List<RecurringBillModel>> processDueAutoBills({
    required RecordBillTransaction recordTransaction,
    DateTime? referenceNow,
  }) async {
    if (_isAutoProcessing) return const [];
    _isAutoProcessing = true;
    final recorded = <RecurringBillModel>[];
    final now = referenceNow ?? DateTime.now();

    try {
      final snapshot = List<RecurringBillModel>.from(_bills);
      for (final bill in snapshot) {
        if (!bill.autoTrack || !bill.isDueNow(now)) continue;

        final due = bill.nextDueDate;
        final tx = _buildTransactionForBill(
          bill,
          paidAt: now,
          deterministicDueDate: due,
        );
        await recordTransaction(tx);
        final updated = bill.copyWith(
          lastPaidDate: now,
          nextDueDate: bill.cycle.nextDate(due),
        );
        await upsertBill(updated);
        recorded.add(updated);
      }
      return recorded;
    } finally {
      _isAutoProcessing = false;
    }
  }

  TransactionModel _buildTransactionForBill(
    RecurringBillModel bill, {
    required DateTime paidAt,
    DateTime? deterministicDueDate,
  }) {
    final due = deterministicDueDate ?? bill.nextDueDate;
    final stamp =
        '${due.year}${due.month.toString().padLeft(2, '0')}${due.day.toString().padLeft(2, '0')}';
    final rawId = 'auto_${bill.id}_$stamp';
    final txId = rawId.length <= 128 ? rawId : rawId.substring(0, 128);
    final note = bill.note.trim().isNotEmpty
        ? bill.note.trim()
        : '${bill.kind.label} · ${bill.cycle.label}';

    return TransactionModel(
      id: txId,
      title: bill.title,
      amount: bill.amount,
      type: TransactionType.expense,
      category: bill.category,
      date: paidAt,
      paymentMethod: bill.paymentMethod,
      note: note,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
