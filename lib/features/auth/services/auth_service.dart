import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  static bool _googleInitialized = false;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  List<String> get linkedProviderIds =>
      currentUser?.providerData.map((info) => info.providerId).toList() ??
      const <String>[];

  bool hasProvider(String providerId) => linkedProviderIds.contains(providerId);

  /// Returns `true` only for accounts created with Email & Password that
  /// have not verified their email yet. Google and Facebook accounts bypass
  /// this check.
  bool requiresEmailVerification(User user) {
    if (user.emailVerified) return false;
    final providerIds = user.providerData
        .map((info) => info.providerId)
        .toSet();
    final hasPassword = providerIds.contains('password');
    final hasSocial =
        providerIds.contains('google.com') ||
        providerIds.contains('facebook.com');
    return hasPassword && !hasSocial;
  }

  User _requireUser() {
    final user = currentUser;
    if (user == null) {
      throw const AuthFailure(
        'You must be signed in to manage security settings.',
      );
    }
    return user;
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    // If idToken returns null on Android, pass serverClientId from
    // Firebase Console -> Auth -> Google -> Web SDK configuration.
    await GoogleSignIn.instance.initialize();
    _googleInitialized = true;
  }

  Future<AuthCredential> _obtainGoogleCredential() async {
    await _ensureGoogleInitialized();
    final GoogleSignInAccount account = await GoogleSignIn.instance
        .authenticate();
    final String? idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const AuthFailure('Could not retrieve Google ID token.');
    }
    return GoogleAuthProvider.credential(idToken: idToken);
  }

  Future<AuthCredential?> _obtainFacebookCredential() async {
    final LoginResult result = await FacebookAuth.instance.login(
      permissions: const ['email', 'public_profile'],
    );

    if (result.status == LoginStatus.cancelled) return null;
    if (result.status != LoginStatus.success || result.accessToken == null) {
      throw AuthFailure(result.message ?? 'Facebook login failed.');
    }

    return FacebookAuthProvider.credential(result.accessToken!.tokenString);
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<User?> reloadUser() async {
    final user = currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      return currentUser;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _requireUser();
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        return await _auth.signInWithPopup(provider);
      }

      final credential = await _obtainGoogleCredential();
      return await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AuthFailure(e.description ?? 'Google sign-in failed.');
    } on FirebaseAuthException catch (e) {
      if (_isUserCancelled(e.code)) return null;
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<UserCredential?> signInWithFacebook() async {
    try {
      if (kIsWeb) {
        final provider = FacebookAuthProvider()..addScope('email');
        return await _auth.signInWithPopup(provider);
      }

      final credential = await _obtainFacebookCredential();
      if (credential == null) return null;
      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      if (_isUserCancelled(e.code)) return null;
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  /// Re-authenticates with the current password and updates to [newPassword].
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _requireUser();
    final email = user.email?.trim();
    if (email == null || email.isEmpty) {
      throw const AuthFailure('No email address is attached to this account.');
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const AuthFailure('Incorrect current password.');
      }
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  /// Adds Email & Password sign-in to a Google-only or Facebook-only account.
  Future<void> setPasswordForAccount({required String newPassword}) async {
    final user = _requireUser();
    final email = user.email?.trim();
    if (email == null || email.isEmpty) {
      throw const AuthFailure(
        'This account has no email address to attach a password to.',
      );
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: newPassword,
      );
      await user.linkWithCredential(credential);
      await user.reload();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  /// Links Google to the currently signed-in account. Returns `false` if cancelled.
  Future<bool> linkGoogle() async {
    final user = _requireUser();
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        await user.linkWithPopup(provider);
      } else {
        final credential = await _obtainGoogleCredential();
        await user.linkWithCredential(credential);
      }
      await user.reload();
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      throw AuthFailure(e.description ?? 'Could not connect Google.');
    } on FirebaseAuthException catch (e) {
      if (_isUserCancelled(e.code)) return false;
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  /// Links Facebook to the currently signed-in account. Returns `false` if cancelled.
  Future<bool> linkFacebook() async {
    final user = _requireUser();
    try {
      if (kIsWeb) {
        final provider = FacebookAuthProvider()..addScope('email');
        await user.linkWithPopup(provider);
      } else {
        final credential = await _obtainFacebookCredential();
        if (credential == null) return false;
        await user.linkWithCredential(credential);
      }
      await user.reload();
      return true;
    } on FirebaseAuthException catch (e) {
      if (_isUserCancelled(e.code)) return false;
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<void> unlinkProvider(String providerId) async {
    final user = _requireUser();
    if (user.providerData.length <= 1) {
      throw const AuthFailure(
        'You must keep at least one sign-in method connected.',
      );
    }

    try {
      await user.unlink(providerId);
      await user.reload();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  /// Re-authenticates the active user before sensitive actions like deletion.
  /// Returns `false` if the user cancels a Google or Facebook prompt.
  Future<bool> reauthenticate({String? currentPassword}) async {
    final user = _requireUser();
    try {
      if (currentPassword != null && currentPassword.isNotEmpty) {
        final email = user.email?.trim();
        if (email == null || email.isEmpty) {
          throw const AuthFailure('No email address found for this account.');
        }
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: currentPassword),
        );
        return true;
      }

      if (hasProvider('google.com')) {
        if (kIsWeb) {
          final provider = GoogleAuthProvider()
            ..setCustomParameters({'prompt': 'select_account'});
          await user.reauthenticateWithPopup(provider);
        } else {
          final credential = await _obtainGoogleCredential();
          await user.reauthenticateWithCredential(credential);
        }
        return true;
      }

      if (hasProvider('facebook.com')) {
        if (kIsWeb) {
          final provider = FacebookAuthProvider()..addScope('email');
          await user.reauthenticateWithPopup(provider);
        } else {
          final credential = await _obtainFacebookCredential();
          if (credential == null) return false;
          await user.reauthenticateWithCredential(credential);
        }
        return true;
      }

      throw const AuthFailure('Please sign in again before continuing.');
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      throw AuthFailure(e.description ?? 'Re-authentication failed.');
    } on FirebaseAuthException catch (e) {
      if (_isUserCancelled(e.code)) return false;
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const AuthFailure('Incorrect current password.');
      }
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<void> deleteCurrentUser() async {
    final user = _requireUser();
    try {
      await user.delete();
      if (!kIsWeb) {
        try {
          if (_googleInitialized) {
            await GoogleSignIn.instance.signOut();
          }
          await FacebookAuth.instance.logOut();
        } catch (_) {}
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseError(e));
    }
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
      await FacebookAuth.instance.logOut();
    }
    await _auth.signOut();
  }

  bool _isUserCancelled(String code) =>
      code == 'popup-closed-by-user' || code == 'cancelled-popup-request';

  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Try a stronger one.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email using a different sign-in method.';
      case 'requires-recent-login':
        return 'For your security, please log out and sign in again before trying this.';
      case 'provider-already-linked':
        return 'This sign-in method is already connected to your account.';
      case 'credential-already-in-use':
        return 'This account is already linked to another Convo user.';
      case 'no-such-provider':
        return 'This sign-in method is not connected to your account.';
      case 'popup-blocked':
        return 'Pop-up was blocked by your browser. Please allow pop-ups and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase Console yet.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
