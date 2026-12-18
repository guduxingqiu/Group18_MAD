import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:what_the_health/features/auth/views/manage_users_screen.dart';
import 'package:what_the_health/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:what_the_health/features/auth/models/user_model.dart';
import 'package:what_the_health/features/auth/repository/mock_auth_repository.dart';
import 'package:what_the_health/features/auth/repository/user_admin_repository.dart';

class _Directory extends MockAuthRepository implements UserAdminRepository {
  String? reason;
  @override
  Future<UserModel?> restoreSession() async => (await fetchUsers()).last;
  @override
  Future<List<UserModel>> fetchUsers() async => [
    for (final r in UserRole.values)
      UserModel(
        id: r.name,
        name: 'Test ${r.name}',
        email: '${r.name}@example.com',
        role: r,
      ),
  ];
  @override
  Future<void> setRole({
    required String adminId,
    required UserModel target,
    required UserRole newRole,
    required String reason,
  }) async {
    this.reason = reason;
  }
}

void main() {
  testWidgets('Admin filters roles and must give a reason before saving', (
    tester,
  ) async {
    final repo = _Directory();
    final auth = AuthViewModel(repo);
    await auth.restoreSession();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          Provider<UserAdminRepository>.value(value: repo),
        ],
        child: const MaterialApp(home: ManageUsersScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Role'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckedPopupMenuItem<int>).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Test healthOfficer'), findsNothing);
    expect(find.text('Test public'), findsOneWidget);
    await tester.tap(find.byTooltip('Change role'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make Health officer'));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
    final field = find.byType(TextFormField);
    expect(tester.getSize(field).width, lessThanOrEqualTo(560));
    final initialHeight = tester.getSize(field).height;
    await tester.enterText(field, 'a' * 450);
    await tester.pumpAndSettle();
    expect(tester.getSize(field).height, greaterThan(initialHeight));
    await tester.enterText(field, '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.reason, isNull);
    await tester.enterText(find.byType(TextFormField), '  Staff appointment  ');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.reason, 'Staff appointment');
  });
}
