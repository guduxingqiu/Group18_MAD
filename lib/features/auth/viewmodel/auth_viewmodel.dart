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
