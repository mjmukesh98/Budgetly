import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.userChanges();

  Future<User> ensureSignedIn() async {
    final existing = _auth.currentUser;
    if (existing != null) return existing;
    return signInAnonymously();
  }

  Future<User> signInAnonymously() async {
    final credential = await _auth.signInAnonymously();
    return credential.user!;
  }

  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    return credential.user!;
  }

  Future<User> linkOrCreateWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final current = _auth.currentUser;
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = displayName?.trim() ?? '';

    final User resultUser;
    if (current != null && current.isAnonymous) {
      final emailCred = EmailAuthProvider.credential(
        email: normalizedEmail,
        password: password,
      );
      final linked = await current.linkWithCredential(emailCred);
      resultUser = linked.user!;
    } else {
      final created = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      resultUser = created.user!;
    }

    if (trimmedName.isNotEmpty) {
      await resultUser.updateDisplayName(trimmedName);
    }
    await resultUser.reload();
    final refreshedUser = _auth.currentUser ?? resultUser;
    try {
      await refreshedUser.getIdToken(true);
    } catch (_) {
      // Non-fatal if token refresh fails transiently.
    }
    return _auth.currentUser ?? refreshedUser;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
  }

  Future<User> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user.',
      );
    }
    await user.updateDisplayName(displayName.trim());
    await user.reload();
    return _auth.currentUser ?? user;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No email account is currently signed in.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user.',
      );
    }
    await user.sendEmailVerification();
  }

  Future<User?> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    await user.reload();
    return _auth.currentUser;
  }

  Future<void> deleteAccount({String? currentPassword}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user.',
      );
    }

    if (!user.isAnonymous) {
      final email = user.email;
      if (email != null && email.isNotEmpty) {
        if (currentPassword == null || currentPassword.isEmpty) {
          throw FirebaseAuthException(
            code: 'requires-recent-login',
            message: 'Password required to delete account.',
          );
        }
        final credential = EmailAuthProvider.credential(
          email: email,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(credential);
      }
    }

    await user.delete();
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
