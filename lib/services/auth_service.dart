import 'package:firebase_auth/firebase_auth.dart';

import 'user_service.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    UserService? userService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _userService = userService ?? UserService();

  final FirebaseAuth _auth;
  final UserService _userService;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({
    required String email,
    required String password,
    String? expectedRole,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid != null && expectedRole != null) {
        final profile = await _userService.getUser(uid);
        if (profile == null) {
          await _auth.signOut();
          throw const AuthException(
            'Account profile not found. Please contact the administrator.',
          );
        }
        if (profile.role != expectedRole) {
          await _auth.signOut();
          throw AuthException(
            'This account is registered as "${profile.role}", '
            'not "$expectedRole". Please select "${_capitalize(profile.role)}" to sign in.',
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException('Unable to sign in. Please try again.');
    }
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? studentId,
    String? department,
    String? batch,
    String? phone,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      final uid = user?.uid;
      if (uid == null) {
        throw const AuthException('Account created, but user ID is missing.');
      }

      await _userService.createStudentProfile(
        uid: uid,
        name: name,
        email: email,
        studentId: studentId,
        department: department,
        batch: batch,
        phone: phone,
      );

      if (user != null && !user.emailVerified) {
        try {
          await user.sendEmailVerification();
        } catch (_) {
          // Non-fatal: user can resend verification email on VerifyEmailScreen.
        }
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } on FirebaseException catch (e) {
      throw AuthException(
        'Profile save failed (${e.code}): ${e.message ?? 'Check Firestore setup.'}',
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Account could not be completed: $e');
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('No signed-in user found.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException(
        'Could not send verification email. Please try again.',
      );
    }
  }

  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      await user.reload();
      return _auth.currentUser?.emailVerified ?? false;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException(
        'Could not check verification status. Please try again.',
      );
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException('Could not send password reset email.');
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      throw const AuthException('Unable to sign out. Please try again.');
    }
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
