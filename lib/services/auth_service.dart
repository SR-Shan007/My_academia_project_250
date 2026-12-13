import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../models/user_model.dart';
import 'activity_service.dart';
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
    ActivityService? activityService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _userService = userService ?? UserService(),
        _activityService = activityService ?? ActivityService();

  final FirebaseAuth _auth;
  final UserService _userService;
  final ActivityService _activityService;

  // Held in memory between sign-up and email verification completion.
  String? pendingName;
  String? pendingDepartment;
  String? pendingPhone;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException('Unable to sign in. Please try again.');
    }
  }

  /// Signs up a SUST student (@student.sust.edu) or IICT teacher (*iict@sust.edu),
  /// sends an email verification link, and does NOT create users/{uid} until verified.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String department = '',
    String phone = '',
  }) async {
    final SustEmailInfo parsed;
    try {
      parsed = SustEmailParser.parse(email);
    } on FormatException catch (e) {
      throw AuthException(e.message);
    }

    if (parsed.isTeacher && department.trim().isEmpty) {
      throw const AuthException('Department is required for teacher sign-up.');
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: parsed.normalizedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Account created, but user session is missing.');
      }

      pendingName = name.trim();
      pendingDepartment = department.trim();
      pendingPhone = phone.trim();

      await user.updateDisplayName(name.trim());
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Account could not be created: $e');
    }
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('No signed-in user found.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException('Could not resend verification email.');
    }
  }

  /// Reloads the current Firebase Auth user and returns whether email is verified.
  Future<bool> reloadAndCheckVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      await user.reload();
      final refreshed = _auth.currentUser;
      if (refreshed != null && refreshed.emailVerified) {
        // Refresh the ID token so Firestore rules see email_verified == true.
        await refreshed.getIdToken(true);
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException('Could not refresh verification status.');
    }
  }

  /// Creates users/{uid} ONLY after emailVerified == true, deriving role from email.
  Future<void> createProfileAfterVerification({
    String? name,
    String? department,
    String? phone,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthException('You must be signed in.');
    }
    if (!user.emailVerified) {
      throw const AuthException('Please verify your email first.');
    }

    final existing = await _userService.getUser(user.uid);
    if (existing != null) return;

    final SustEmailInfo parsed;
    try {
      parsed = SustEmailParser.parse(user.email!);
    } on FormatException catch (e) {
      throw AuthException(e.message);
    }

    final resolvedName = (name ?? pendingName ?? user.displayName ?? '').trim();
    final resolvedDept = (department ?? pendingDepartment ?? '').trim();
    final resolvedPhone = (phone ?? pendingPhone ?? '').trim();

    if (resolvedName.isEmpty) {
      throw const AuthException('Full name is required to finish setup.');
    }
    if (parsed.isTeacher && resolvedDept.isEmpty) {
      throw const AuthException('Department is required for teachers.');
    }

    final profile = UserModel(
      uid: user.uid,
      name: resolvedName,
      email: parsed.normalizedEmail,
      role: parsed.role,
      active: true,
      phone: resolvedPhone,
      department: resolvedDept,
      createdAt: DateTime.now(),
      studentId: parsed.studentId,
      batch: parsed.batch,
      deptCode: parsed.deptCode,
      roll: parsed.roll,
    );

    try {
      await _userService.createUserDoc(profile);
      await _activityService.log(
        message: 'Verified ${parsed.role} joined: $resolvedName',
        actorId: user.uid,
        type: 'user',
      );
      pendingName = null;
      pendingDepartment = null;
      pendingPhone = null;
    } on FirebaseException catch (e) {
      throw AuthException(
        'Profile creation failed (${e.code}): ${e.message ?? 'Check Firestore rules.'}',
      );
    }
  }

  /// Creates a new admin account from the Admin Portal using a temporary
  /// secondary FirebaseApp so the currently signed-in admin stays logged in.
  Future<UserModel> createAdminAccount({
    required String name,
    required String email,
    required String password,
    required String actorId,
    String department = '',
    String phone = '',
  }) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedDept = department.trim();
    final trimmedPhone = phone.trim();

    if (trimmedName.isEmpty) {
      throw const AuthException('Full name is required.');
    }
    if (AppUtils.validateEmail(normalizedEmail) != null) {
      throw const AuthException('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }

    final secondaryAppName =
        'admin_creator_${DateTime.now().microsecondsSinceEpoch}';
    FirebaseApp? secondaryApp;
    FirebaseAuth? secondaryAuth;

    try {
      secondaryApp = await Firebase.initializeApp(
        name: secondaryAppName,
        options: Firebase.app().options,
      );
      secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final newUser = credential.user;
      if (newUser == null) {
        throw const AuthException(
          'Account created, but user information is missing.',
        );
      }

      await newUser.updateDisplayName(trimmedName);
      await newUser.sendEmailVerification();

      final profile = UserModel(
        uid: newUser.uid,
        name: trimmedName,
        email: normalizedEmail,
        role: AppRoles.admin,
        active: true,
        phone: trimmedPhone,
        department: trimmedDept,
        createdAt: DateTime.now(),
      );

      try {
        await _userService.createUserDoc(profile);
      } on FirebaseException catch (e) {
        // Avoid leaving an orphaned Auth user if Firestore rules reject creation.
        try {
          await newUser.delete();
        } catch (_) {}
        if (e.code == 'permission-denied') {
          throw const AuthException(
            'Permission denied creating admin profile. Make sure updated firestore.rules are deployed.',
          );
        }
        throw AuthException(
          'Admin profile creation failed (${e.code}): ${e.message ?? 'Please try again.'}',
        );
      }

      try {
        await _activityService.log(
          message: 'Created admin account: $trimmedName ($normalizedEmail)',
          actorId: actorId,
          type: 'user',
        );
      } catch (_) {
        // Audit log is best-effort and should not fail account creation.
      }

      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Could not create admin account: $e');
    } finally {
      try {
        await secondaryAuth?.signOut();
      } catch (_) {}
      try {
        await secondaryApp?.delete();
      } catch (_) {}
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException('Could not send password reset email.');
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthException('You must be signed in to change your password.');
    }
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e));
    } catch (_) {
      throw const AuthException('Could not change password. Please try again.');
    }
  }

  Future<void> signOut() async {
    pendingName = null;
    pendingDepartment = null;
    pendingPhone = null;
    try {
      await _auth.signOut();
    } catch (_) {
      throw const AuthException('Unable to sign out. Please try again.');
    }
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
      case 'requires-recent-login':
        return 'Please sign in again before changing your password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
