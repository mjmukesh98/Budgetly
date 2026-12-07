import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_strings.dart';
import '../services/auth_service.dart';

typedef AuthProfileSyncCallback = Future<void> Function(
  User user, {
  String? displayName,
});

typedef AuthAccountDeleteCallback = Future<void> Function(String uid);

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    this._authService,
    this._onProfileSync,
    this._onAccountDelete,
  });

  static const String _guestConfirmedKey = 'ledgerflow_guest_confirmed';

  final AuthService? _authService;
  final AuthProfileSyncCallback? _onProfileSync;
  final AuthAccountDeleteCallback? _onAccountDelete;
  StreamSubscription<User?>? _authSub;

  User? _user;
  bool _isBusy = false;
  bool _isInitialized = false;
  bool _hasGuestConfirmation = false;
  String? _errorMessage;

  bool get isFirebaseEnabled => _authService != null;
  User? get user => _user;
  String? get uid => _user?.uid;
  String? get email => _user?.email;
  String? get displayName => _user?.displayName;
  bool get isAnonymous => _user?.isAnonymous ?? true;
  bool get isSignedIn => _user != null;
  bool get isEmailSynced => _user != null && !(_user?.isAnonymous ?? true);
  bool get isEmailVerified => _user?.emailVerified ?? false;
  bool get shouldEnterHome =>
      isEmailSynced || (isSignedIn && _hasGuestConfirmation);
  bool get isBusy => _isBusy;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    final service = _authService;
    if (service == null) {
      _isInitialized = true;
      notifyListeners();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    _hasGuestConfirmation = prefs.getBool(_guestConfirmedKey) ?? false;
    _user = service.currentUser;
    _authSub?.cancel();
    _authSub = service.authStateChanges().listen((user) {
      _user = user;
      notifyListeners();
    });
    if (_user != null) {
      unawaited(_syncProfileSafely(_user!));
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> continueAsGuest() async {
    final service = _authService;
    if (service == null) return true;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await service.ensureSignedIn();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_guestConfirmedKey, true);
      _hasGuestConfirmation = true;
      await _syncProfileSafely(_user!);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Guest sign-in failed: $e');
      _errorMessage = AppStrings.errAuthFailed;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final service = _authService;
    if (service == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await service.signInWithEmail(email: email, password: password);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_guestConfirmedKey);
      _hasGuestConfirmation = false;
      await _syncProfileSafely(_user!);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Email sign-in failed: $e');
      _errorMessage = AppStrings.errAuthFailed;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> linkOrCreateAccount({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final service = _authService;
    if (service == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await service.linkOrCreateWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_guestConfirmedKey);
      _hasGuestConfirmation = false;
      await _syncProfileSafely(_user!, displayName: displayName);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Account creation/linking failed: $e');
      _errorMessage = AppStrings.errAuthFailed;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    final service = _authService;
    if (service == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await service.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Password reset failed: $e');
      _errorMessage = AppStrings.couldNotSendResetEmail;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> updateDisplayName(String displayName) async {
    final service = _authService;
    if (service == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await service.updateDisplayName(displayName);
      await _syncProfileSafely(_user!, displayName: displayName.trim());
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Display name update failed: $e');
      _errorMessage = AppStrings.errProfileUpdate;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final service = _authService;
    if (service == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await service.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Password change failed: $e');
      _errorMessage = AppStrings.errPasswordChange;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> sendEmailVerification() async {
    final service = _authService;
    if (service == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await service.sendEmailVerification();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Send email verification failed: $e');
      _errorMessage = AppStrings.errEmailVerification;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> refreshEmailVerification() async {
    final service = _authService;
    if (service == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await service.reloadUser();
      return _user?.emailVerified ?? false;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Refresh verification failed: $e');
      _errorMessage = AppStrings.errEmailVerification;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAccount({String? currentPassword}) async {
    final service = _authService;
    final currentUid = _user?.uid;
    if (service == null || currentUid == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_onAccountDelete != null) {
        await _onAccountDelete(currentUid);
      }
      await service.deleteAccount(currentPassword: currentPassword);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_guestConfirmedKey);
      _hasGuestConfirmation = false;
      _user = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
      return false;
    } catch (e) {
      debugPrint('Account deletion failed: $e');
      _errorMessage = AppStrings.errDeleteAccount;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    final service = _authService;
    if (service == null) return;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await service.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_guestConfirmedKey);
      _hasGuestConfirmation = false;
      _user = null;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e);
    } catch (e) {
      debugPrint('Sign-out failed: $e');
      _errorMessage = AppStrings.errAuthFailed;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _syncProfileSafely(User user, {String? displayName}) async {
    final callback = _onProfileSync;
    if (callback == null) return;
    try {
      await callback(user, displayName: displayName);
    } catch (e) {
      debugPrint('Failed to sync user profile in Firestore: $e');
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    debugPrint('FirebaseAuthException [${e.code}]: ${e.message}');
    switch (e.code) {
      case 'invalid-email':
        return AppStrings.authErrInvalidEmail;
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AppStrings.authErrInvalidCredential;
      case 'email-already-in-use':
      case 'credential-already-in-use':
        return AppStrings.authErrEmailInUse;
      case 'weak-password':
        return AppStrings.authErrWeakPassword;
      case 'user-disabled':
        return AppStrings.authErrUserDisabled;
      case 'too-many-requests':
        return AppStrings.authErrTooManyRequests;
      case 'network-request-failed':
        return AppStrings.authErrNetwork;
      case 'requires-recent-login':
        return AppStrings.authErrRecentLogin;
      default:
        return AppStrings.errAuthFailed;
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
