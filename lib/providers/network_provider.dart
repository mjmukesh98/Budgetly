import 'dart:async';

import 'package:flutter/widgets.dart';

import '../services/network_service.dart';

class NetworkProvider extends ChangeNotifier with WidgetsBindingObserver {
  NetworkProvider({
    NetworkService? networkService,
    this.monitoringEnabled = true,
    this._offlinePollInterval = const Duration(seconds: 5),
  }) : _networkService = networkService ?? const NetworkService();

  final NetworkService _networkService;
  final bool monitoringEnabled;
  final Duration _offlinePollInterval;

  bool _isOnline = true;
  bool _isChecking = false;
  bool _isDialogOpen = false;
  bool _hasPromptedOffline = false;
  bool _observerRegistered = false;
  Timer? _offlinePollTimer;
  Future<bool>? _inFlightCheck;

  bool get isOnline => _isOnline;
  bool get isChecking => _isChecking;
  bool get isDialogOpen => _isDialogOpen;
  bool get shouldAutoPromptOffline =>
      monitoringEnabled && !_isOnline && !_hasPromptedOffline && !_isDialogOpen;

  Future<void> initialize() async {
    if (!monitoringEnabled) {
      _isOnline = true;
      return;
    }
    if (!_observerRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _observerRegistered = true;
    }
    await checkNow();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && monitoringEnabled) {
      unawaited(checkNow());
    }
  }

  Future<bool> checkNow() {
    if (!monitoringEnabled) {
      return Future<bool>.value(true);
    }
    if (_inFlightCheck != null) {
      return _inFlightCheck!;
    }

    _isChecking = true;
    notifyListeners();

    final future = _runCheck();
    _inFlightCheck = future;
    return future;
  }

  Future<bool> _runCheck() async {
    try {
      final online = await _networkService.hasInternet();
      _applyStatus(online);
      return online;
    } finally {
      _isChecking = false;
      _inFlightCheck = null;
      notifyListeners();
    }
  }

  void markOffline() {
    if (!monitoringEnabled) return;
    _applyStatus(false);
    notifyListeners();
  }

  void markOfflinePromptHandled() {
    if (!_hasPromptedOffline) {
      _hasPromptedOffline = true;
    }
  }

  void setDialogOpen(bool open) {
    _isDialogOpen = open;
  }

  void _applyStatus(bool online) {
    _isOnline = online;
    if (online) {
      _hasPromptedOffline = false;
      _offlinePollTimer?.cancel();
      _offlinePollTimer = null;
    } else {
      _startOfflinePolling();
    }
  }

  void _startOfflinePolling() {
    if (!monitoringEnabled || _offlinePollTimer != null) return;
    _offlinePollTimer = Timer.periodic(_offlinePollInterval, (_) {
      if (!_isChecking) {
        unawaited(checkNow());
      }
    });
  }

  @override
  void dispose() {
    _offlinePollTimer?.cancel();
    if (_observerRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _observerRegistered = false;
    }
    super.dispose();
  }
}
