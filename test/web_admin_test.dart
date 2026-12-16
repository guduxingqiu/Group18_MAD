import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:what_the_health/admin_main.dart';
import 'package:what_the_health/features/auth/models/user_model.dart';
import 'package:what_the_health/features/auth/repository/mock_auth_repository.dart';
import 'package:what_the_health/features/auth/repository/user_admin_repository.dart';
import 'package:what_the_health/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:what_the_health/features/report_submission/models/audit_log.dart';
import 'package:what_the_health/features/report_submission/repository/mock_report_repository.dart';
import 'package:what_the_health/features/report_submission/repository/report_repository.dart';

const _admin = UserModel(
  id: 'admin-id',
  name: 'Demo Admin',
  email: 'admin@example.com',
  role: UserRole.admin,
);
const _member = UserModel(
  id: 'member-id',
  name: 'Demo Member',
  email: 'member@example.com',
  role: UserRole.public,
);

class _Session extends MockAuthRepository {
  _Session(this.user);
  final UserModel user;

  @override
  Future<UserModel?> restoreSession() async => user;
}

class _AdminData extends MockReportRepository implements UserAdminRepository {
  final changes = <AuditLog>[];
  int directoryReads = 0;

  @override
  Future<List<UserModel>> fetchUsers() async {
    directoryReads++;
    return [_admin, _member];
  }

  @override
  Future<void> setRole({
    required String adminId,
    required UserModel target,
    required UserRole newRole,
  }) async {
    changes.add(
      AuditLog(
        id: 'change',
        reportId: target.id,
        action: 'role_changed',
        performedBy: adminId,
        timestamp: DateTime(2026, 12, 16),
      ),
    );
  }

  @override
  Future<List<AuditLog>> fetchAuditLogs() async => changes;
}

Widget _app(UserModel user, _AdminData data) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AuthViewModel(_Session(user))),
    Provider<UserAdminRepository>.value(value: data),
    Provider<ReportRepository>.value(value: data),
  ],
  child: const AdminApp(),
);

void main() {
  testWidgets('non-admin sessions cannot load the directory', (tester) async {
    final data = _AdminData();
    await tester.pumpWidget(_app(_member, data));
    await tester.pumpAndSettle();
    expect(
      find.text('This panel requires an administrator account.'),
      findsOneWidget,
    );
    expect(data.directoryReads, 0);
  });

  testWidgets('admin can search, change roles and read the audit trail', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    final data = _AdminData();
    await tester.pumpWidget(_app(_admin, data));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'member@');
    await tester.pumpAndSettle();
    expect(find.text('Demo Member'), findsOneWidget);
    expect(find.text('Demo Admin (you)'), findsNothing);
    await tester.tap(find.byTooltip('Change role'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make Health officer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(data.changes, hasLength(1));

    await tester.tap(find.text('Audit Trail'));
    await tester.pumpAndSettle();
    expect(find.text('Role changed for user member-id'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(375, 720));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
