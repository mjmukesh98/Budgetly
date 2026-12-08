import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils/formatters.dart';
import '../models/recurring_bill_model.dart';

abstract interface class BillNotificationScheduler {
  Future<bool> requestPermissions();
  Future<void> syncBillReminders(
    List<RecurringBillModel> bills, {
    required String currencyCode,
  });
  Future<void> notifyBillSaved(
    RecurringBillModel bill, {
    required String currencyCode,
  });
  Future<void> cancelBillReminder(String billId);
  Future<void> showTestNotification();
}

class NotificationService implements BillNotificationScheduler {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'budgetly_bill_reminders';
  static const String channelName = 'Bill & Subscription Reminders';
  static const String channelDescription =
      'Alerts before upcoming recurring bills, rent, utilities, and renewal dates.';
  static const int _testNotificationId = 0;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final Set<int> _knownScheduledIds = <int>{};

  bool _initialized = false;
  bool _timezonesInitialized = false;
  VoidCallback? _onBillNotificationTap;

  Future<void> initialize({VoidCallback? onBillNotificationTap}) async {
    _onBillNotificationTap = onBillNotificationTap;
    if (_initialized || kIsWeb) return;

    _ensureTimezonesInitialized();

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          _onBillNotificationTap?.call();
        },
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.high,
          ),
        );
      }

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService initialization skipped: $e');
    }
  }

  void setOnBillNotificationTap(VoidCallback? callback) {
    _onBillNotificationTap = callback;
  }

  @override
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    if (!_initialized) {
      await initialize(onBillNotificationTap: _onBillNotificationTap);
    }

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macPlugin = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        final granted = await macPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (e) {
      debugPrint('Notification permission request error: $e');
    }
    return false;
  }

  @override
  Future<void> syncBillReminders(
    List<RecurringBillModel> bills, {
    required String currencyCode,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize(onBillNotificationTap: _onBillNotificationTap);
    }
    if (!_initialized) return;

    final activeIds = <int>{};
    for (final bill in bills) {
      final id = notificationIdForBill(bill.id);
      if (bill.isActive && bill.remindersEnabled) {
        activeIds.add(id);
        await _scheduleBillIfFuture(bill, currencyCode: currencyCode);
      } else {
        await _cancelById(id);
      }
    }

    final removedIds = _knownScheduledIds.difference(activeIds).toList();
    for (final id in removedIds) {
      await _cancelById(id);
    }

    _knownScheduledIds
      ..clear()
      ..addAll(activeIds);
  }

  @override
  Future<void> notifyBillSaved(
    RecurringBillModel bill, {
    required String currencyCode,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize(onBillNotificationTap: _onBillNotificationTap);
    }
    if (!_initialized) return;

    final id = notificationIdForBill(bill.id);
    if (!bill.isActive || !bill.remindersEnabled) {
      await _cancelById(id);
      _knownScheduledIds.remove(id);
      return;
    }

    _knownScheduledIds.add(id);
    await _scheduleBillIfFuture(bill, currencyCode: currencyCode);

    // If the newly saved/updated bill is already inside its reminder window,
    // immediately deliver a reminder notification so the user gets timely alert.
    if (bill.shouldRemind()) {
      await _showImmediateBillNotification(
        id: id,
        bill: bill,
        currencyCode: currencyCode,
      );
    }
  }

  @override
  Future<void> cancelBillReminder(String billId) async {
    if (kIsWeb || !_initialized) return;
    final id = notificationIdForBill(billId);
    await _cancelById(id);
    _knownScheduledIds.remove(id);
  }

  @override
  Future<void> showTestNotification() async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize(onBillNotificationTap: _onBillNotificationTap);
    }
    if (!_initialized) return;

    await requestPermissions();

    try {
      await _plugin.show(
        id: _testNotificationId,
        title: 'Budgetly Bill Reminder',
        body:
            'Notifications are active! You will be alerted before upcoming bills and renewals.',
        notificationDetails: _notificationDetails(),
        payload: 'test_bill_reminder',
      );
    } catch (e) {
      debugPrint('Failed to show test notification: $e');
    }
  }

  Future<void> _scheduleBillIfFuture(
    RecurringBillModel bill, {
    required String currencyCode,
  }) async {
    _ensureTimezonesInitialized();
    final id = notificationIdForBill(bill.id);
    final now = DateTime.now();

    final triggerDate = computeReminderTriggerDate(
      nextDueDate: bill.nextDueDate,
      reminderDaysBefore: bill.reminderDaysBefore,
      now: now,
    );
    if (triggerDate == null) {
      return;
    }

    try {
      final scheduledTz = tz.TZDateTime(
        tz.local,
        triggerDate.year,
        triggerDate.month,
        triggerDate.day,
        triggerDate.hour,
        triggerDate.minute,
      );
      final message = buildReminderCopy(bill, currencyCode: currencyCode);

      await _plugin.zonedSchedule(
        id: id,
        title: message.title,
        body: message.body,
        scheduledDate: scheduledTz,
        notificationDetails: _notificationDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: bill.id,
      );
    } catch (e) {
      debugPrint('Failed to schedule bill notification for ${bill.id}: $e');
    }
  }

  Future<void> _showImmediateBillNotification({
    required int id,
    required RecurringBillModel bill,
    required String currencyCode,
  }) async {
    try {
      final message = buildReminderCopy(bill, currencyCode: currencyCode);
      await _plugin.show(
        id: id,
        title: message.title,
        body: message.body,
        notificationDetails: _notificationDetails(),
        payload: bill.id,
      );
    } catch (e) {
      debugPrint('Failed to show immediate bill notification: $e');
    }
  }

  Future<void> _cancelById(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Failed to cancel notification $id: $e');
    }
  }

  NotificationDetails _notificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  void _ensureTimezonesInitialized() {
    if (_timezonesInitialized) return;
    tz_data.initializeTimeZones();
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    final tzName = now.timeZoneName;

    tz.Location? matched;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      final zone = loc.currentTimeZone;
      if (zone.offset == offset && zone.abbreviation == tzName) {
        matched = loc;
        break;
      }
    }
    matched ??= tz.timeZoneDatabase.locations.values.cast<tz.Location?>().firstWhere(
          (loc) =>
              loc != null &&
              !loc.name.startsWith('Etc/') &&
              loc.currentTimeZone.offset == offset,
          orElse: () => null,
        );
    matched ??= tz.timeZoneDatabase.locations.values.cast<tz.Location?>().firstWhere(
          (loc) => loc != null && loc.currentTimeZone.offset == offset,
          orElse: () => null,
        );

    tz.setLocalLocation(matched ?? tz.UTC);
    _timezonesInitialized = true;
  }

  @visibleForTesting
  static int notificationIdForBill(String billId) {
    var hash = 0x811c9dc5;
    for (final codeUnit in billId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  /// Returns the next local DateTime (at 9:00 AM) when a scheduled notification
  /// should fire, or `null` if both the reminder date and due date are already
  /// in the past relative to [now].
  @visibleForTesting
  static DateTime? computeReminderTriggerDate({
    required DateTime nextDueDate,
    required int reminderDaysBefore,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final reminderDay = DateTime(
      nextDueDate.year,
      nextDueDate.month,
      nextDueDate.day - reminderDaysBefore,
      9,
      0,
    );
    if (reminderDay.isAfter(reference)) {
      return reminderDay;
    }

    final dueMorning = DateTime(
      nextDueDate.year,
      nextDueDate.month,
      nextDueDate.day,
      9,
      0,
    );
    if (dueMorning.isAfter(reference)) {
      return dueMorning;
    }

    return null;
  }

  @visibleForTesting
  static ({String title, String body}) buildReminderCopy(
    RecurringBillModel bill, {
    required String currencyCode,
    DateTime? referenceNow,
  }) {
    final days = bill.daysUntilDue(referenceNow);
    final amountText = AppFormatters.currency(
      bill.amount,
      currencyCode: currencyCode,
    );
    final dateText = AppFormatters.friendlyDate(bill.nextDueDate);

    if (days < 0) {
      final overdue = -days;
      return (
        title: 'Overdue Bill: ${bill.title}',
        body:
            '$amountText was due $overdue day${overdue == 1 ? '' : 's'} ago ($dateText).',
      );
    }
    if (days == 0) {
      return (
        title: 'Bill Due Today: ${bill.title}',
        body: '$amountText is due today (${bill.kind.label}).',
      );
    }
    if (days == 1) {
      return (
        title: 'Bill Due Tomorrow: ${bill.title}',
        body: '$amountText is due tomorrow ($dateText).',
      );
    }
    return (
      title: 'Upcoming Bill: ${bill.title}',
      body: '$amountText is due in $days days ($dateText).',
    );
  }
}
