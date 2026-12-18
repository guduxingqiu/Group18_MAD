import '../models/user_model.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
}

class EmailVerificationRequired extends AuthException {
  const EmailVerificationRequired()
    : super('Verify your email before continuing.');
}

abstract class AuthRepository {
  Future<UserModel> login(String email, String password);
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  });
  Future<UserModel?> restoreSession();
  Future<UserModel> confirmEmailVerification();
  Future<void> resendVerificationEmail();
  Future<void> changePassword(
    UserModel user,
    String oldPassword,
    String newPassword,
  );
  Future<void> sendPasswordReset(String email);
  Future<void> updateDisplayName(UserModel user, String name);
  Future<void> logout();
}
