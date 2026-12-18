import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../repository/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repo;
  AuthViewModel(this._repo);

  bool _isLoading = false;
  String? _errorMessage;
  UserModel? _currentUser;

  bool verificationPending = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<bool> login(String email, String password) async {
    // A failed attempt must never report success from a previous session.
    _currentUser = null;
    _isLoading = true;
    verificationPending = false;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _repo.login(email, password);
    } on EmailVerificationRequired {
      verificationPending = true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return _currentUser != null;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    verificationPending = false;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _repo.register(
        name: name,
        email: email,
        password: password,
      );
    } on EmailVerificationRequired {
      verificationPending = true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return _currentUser != null;
  }

  Future<UserModel?> restoreSession() async {
    try {
      _currentUser = await _repo.restoreSession();
    } on EmailVerificationRequired {
      verificationPending = true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not restore your session. Please sign in.';
    }
    return _currentUser;
  }

  Future<void> confirmEmailVerification() async {
    _currentUser = await _repo.confirmEmailVerification();
    verificationPending = false;
    notifyListeners();
  }

  Future<void> resendVerificationEmail() => _repo.resendVerificationEmail();

  Future<void> changeDisplayName(String input) async {
    final user = _currentUser;
    final name = input.trim();
    if (user == null)
      throw const AuthException('Could not change your name. Try again.');
    if (name.length < 2 || name.length > 50) {
      throw const AuthException('Use 2 to 50 characters.');
    }
    await _repo.updateDisplayName(user, name);
    if (_currentUser?.id != user.id) return;
    _currentUser = UserModel(
      id: user.id,
      name: name,
      email: user.email,
      role: user.role,
    );
    notifyListeners();
  }

  static String? passwordError(String password) {
    final valid =
        password.length >= 8 &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[0-9]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9\s]').hasMatch(password);
    return valid
        ? null
        : 'Use 8 or more characters, an uppercase letter, a number, and a symbol.';
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    final user = _currentUser;
    if (user == null)
      throw const AuthException('Sign in again to change your password.');
    final error = passwordError(newPassword);
    if (error != null) throw AuthException(error);
    await _repo.changePassword(user, oldPassword, newPassword);
  }

  Future<void> sendPasswordReset(String email) =>
      _repo.sendPasswordReset(email);

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> logout() async {
    await _repo.logout();
    _currentUser = null;
    verificationPending = false;
    notifyListeners();
  }
}
