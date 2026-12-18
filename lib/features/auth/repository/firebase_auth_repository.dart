import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({this.languageCode});

  final String Function()? languageCode;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Future<UserModel> login(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return await _loadProfile(cred.user!);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      await _validateRegistrationPassword(password);
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;

      try {
        await _db.collection('users').doc(user.uid).set({
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'requiresEmailVerification': true,
          'role': UserRole.public.name, // self-registration is always public
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        await user.delete(); // don't leave an account without a profile
        throw const AuthException(
          'Could not create your profile. Please try again.',
        );
      }

      try {
        await resendVerificationEmail();
      } on AuthException {
        // Registration is complete. The verification screen can retry sending.
      }
      throw const EmailVerificationRequired();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  @override
  Future<UserModel?> restoreSession() async {
    final user = await _auth.authStateChanges().first;
    if (user == null) return null;
    return _loadProfile(user, restoring: true);
  }

  @override
  Future<void> resendVerificationEmail() async {
    final account = _auth.currentUser;
    if (account == null)
      throw const AuthException('Sign in again to verify your email.');
    try {
      final language = languageCode?.call();
      if (language != null) {
        await _auth.setLanguageCode(language == 'zh' ? 'zh-CN' : language);
      }
      await account.sendEmailVerification().timeout(
        const Duration(seconds: 12),
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_message(error));
    } catch (_) {
      throw const AuthException(
        'Could not send the verification email. Try again.',
      );
    }
  }

  @override
  Future<UserModel> confirmEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null)
      throw const AuthException('Sign in again to verify your email.');
    return _loadProfile(user);
  }

  @override
  Future<void> changePassword(
    UserModel account,
    String oldPassword,
    String newPassword,
  ) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || user.uid != account.id)
      throw const AuthException('Sign in again to change your password.');
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: oldPassword),
      );
    } on FirebaseAuthException catch (e) {
      if ([
        'wrong-password',
        'invalid-credential',
        'invalid-login-credentials',
      ].contains(e.code))
        throw const AuthException('Old password is incorrect.');
      throw AuthException(_message(e));
    }
    await _validateRegistrationPassword(newPassword);
    if (_auth.currentUser?.uid != user.uid)
      throw const AuthException('Sign in again to change your password.');
    try {
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      final language = languageCode?.call();
      if (language != null) {
        await _auth.setLanguageCode(language == 'zh' ? 'zh-CN' : language);
      }
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Give the same response for existing and unknown addresses.
      if (e.code == 'user-not-found') return;
      if (e.code == 'invalid-email') {
        throw const AuthException('Enter a valid email address');
      }
      throw AuthException(_message(e));
    }
  }

  @override
  Future<void> updateDisplayName(UserModel user, String name) async {
    final account = _auth.currentUser;
    if (account == null || account.uid != user.id) {
      throw const AuthException('Could not change your name. Try again.');
    }

    try {
      await _db
          .collection('users')
          .doc(account.uid)
          .update({'name': name})
          .timeout(const Duration(seconds: 12));
    } on FirebaseException catch (error) {
      throw AuthException(switch (error.code) {
        'permission-denied' => 'You do not have permission to do that',
        'unavailable' => 'No internet connection',
        _ => 'Could not change your name. Try again.',
      });
    }

    // Firestore is authoritative for the app and the admin directory.
    // Keep the Authentication display name in sync when its update succeeds.
    if (_auth.currentUser?.uid == account.uid) {
      try {
        await account
            .updateDisplayName(name)
            .timeout(const Duration(seconds: 12));
      } catch (_) {
        // The name is already saved in Firestore. A later save can retry the mirror.
      }
    }
  }

  @override
  Future<void> logout() => _auth.signOut();

  Future<UserModel> _loadProfile(User user, {bool restoring = false}) async {
    final ref = _db.collection('users').doc(user.uid);
    // Prefer the server's role. Firestore can return the saved profile offline.
    final doc = await ref.get();
    if (restoring && doc.metadata.isFromCache && !doc.exists) {
      throw const AuthException(
        'Connect to the internet to load your profile.',
      );
    }
    final data = doc.data();
    if (data == null) {
      await _auth.signOut();
      throw const AuthException('Account profile not found');
    }
    if (data['requiresEmailVerification'] == true && !user.emailVerified) {
      try {
        await user.reload().timeout(const Duration(seconds: 12));
        final refreshed = _auth.currentUser;
        if (refreshed == null ||
            refreshed.uid != user.uid ||
            !refreshed.emailVerified) {
          throw const EmailVerificationRequired();
        }
        await refreshed.getIdToken(true);
      } on EmailVerificationRequired {
        rethrow;
      } catch (_) {
        throw const AuthException(
          'Could not check email verification. Try again.',
        );
      }
    }
    return UserModel(
      id: user.uid,
      name: (data['name'] as String?) ?? user.displayName ?? '',
      email: data['email'] as String? ?? user.email ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == data['role'],
        orElse: () => UserRole.public,
      ),
    );
  }

  Future<void> _validateRegistrationPassword(String password) async {
    final PasswordValidationStatus status;
    try {
      status = await _auth
          .validatePassword(_auth, password)
          .timeout(const Duration(seconds: 12));
    } on FirebaseAuthException catch (error) {
      throw AuthException(_message(error));
    } catch (_) {
      throw const AuthException(
        'Could not check the password policy. Try again.',
      );
    }
    if (status.isValid) return;
    if (!status.meetsMinPasswordLength) {
      throw const AuthException(
        'Your password is shorter than the required minimum.',
      );
    }
    if (!status.meetsMaxPasswordLength) {
      throw const AuthException(
        'Your password is longer than the allowed maximum.',
      );
    }
    if (!status.meetsLowercaseRequirement) {
      throw const AuthException('Add a lowercase letter to your password.');
    }
    if (!status.meetsUppercaseRequirement) {
      throw const AuthException('Add an uppercase letter to your password.');
    }
    if (!status.meetsDigitsRequirement) {
      throw const AuthException('Add a number to your password.');
    }
    if (!status.meetsSymbolsRequirement) {
      throw const AuthException(
        'Add an allowed symbol to your password, such as ! or #.',
      );
    }
    throw const AuthException(
      'Your password does not meet the current requirements.',
    );
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-email':
        return 'Invalid email or password';
      case 'email-already-in-use':
        return 'This email is already registered';
      case 'weak-password':
      case 'password-does-not-meet-requirements':
        return 'Your password does not meet the current requirements.';
      case 'network-request-failed':
        return 'No internet connection';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
