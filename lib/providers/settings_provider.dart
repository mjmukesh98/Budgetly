import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../services/finance_repository.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._repository);

  final FinanceRepository _repository;
  StreamSubscription<AppSettings>? _subscription;

  AppSettings _settings = const AppSettings();
  bool _isLoaded = false;

  AppSettings get settings => _settings;
  ThemeMode get themeMode => _settings.themeMode;
  String get currencyCode => _settings.currencyCode;
  double get monthlyBudgetGoal => _settings.monthlyBudgetGoal;
  bool get isLoaded => _isLoaded;

  Future<void> load() async {
    final previousSubscription = _subscription;
    _subscription = null;
    unawaited(previousSubscription?.cancel());
    final completer = Completer<void>();

    _subscription = _repository.watchSettings().listen(
      (value) {
        _settings = value;
        _isLoaded = true;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
      onError: (_) {
        _isLoaded = true;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
    );

    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {},
    );
  }

  Future<void> refresh() => load();

  Future<void> setThemeMode(ThemeMode mode) async {
    final previous = _settings;
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    try {
      await _repository.saveSettings(_settings);
    } catch (_) {
      _settings = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> setCurrencyCode(String code) async {
    final previous = _settings;
    _settings = _settings.copyWith(currencyCode: code);
    notifyListeners();
    try {
      await _repository.saveSettings(_settings);
    } catch (_) {
      _settings = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> setMonthlyBudgetGoal(double goal) async {
    final previous = _settings;
    _settings = _settings.copyWith(monthlyBudgetGoal: goal);
    notifyListeners();
    try {
      await _repository.saveSettings(_settings);
    } catch (_) {
      _settings = previous;
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
