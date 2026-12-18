import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../repository/auth_repository.dart';
import '../repository/user_admin_repository.dart';

class AdminViewModel extends ChangeNotifier {
  final UserAdminRepository _repo;
  AdminViewModel(this._repo);

  List<UserModel> _users = [];
  bool isLoading = false;
  bool isSaving = false;
  bool _disposed = false;
  String? errorMessage;
  String _query = '';

  UserRole? filter;
  void setFilter(UserRole? value) {
    filter = value;
    notifyListeners();
  }

  List<UserModel> get users =>
      _matching.where((u) => filter == null || u.role == filter).toList();
  List<UserModel> get _matching {
    if (_query.isEmpty) return _users;
    final q = _query.toLowerCase();
    return _users
        .where(
          (u) =>
              u.name.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q),
        )
        .toList();
  }

  void setQuery(String value) {
    _query = value.trim();
    notifyListeners();
  }

  Future<void> load() async {
    if (isLoading || isSaving) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      _users = await _repo.fetchUsers();
    } on AuthException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not load users';
    }
    isLoading = false;
    if (!_disposed) notifyListeners();
  }

  Future<bool> setRole({
    required String adminId,
    required UserModel target,
    required UserRole newRole,
    required String reason,
  }) async {
    if (isSaving || isLoading) return false;
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repo.setRole(
        adminId: adminId,
        target: target,
        newRole: newRole,
        reason: reason,
      );
      final i = _users.indexWhere((u) => u.id == target.id);
      if (i != -1) {
        _users[i] = UserModel(
          id: target.id,
          name: target.name,
          email: target.email,
          role: newRole,
        );
      }
      return true;
    } on AuthException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not change the role';
    } finally {
      isSaving = false;
      if (!_disposed) notifyListeners();
    }
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
