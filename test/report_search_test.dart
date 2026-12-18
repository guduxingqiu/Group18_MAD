import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:what_the_health/features/report_submission/models/report_code.dart';
import 'package:geolocator/geolocator.dart';
import 'package:what_the_health/features/report_submission/views/report_search.dart';
import 'package:what_the_health/features/report_submission/views/report_form_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:what_the_health/features/report_submission/models/audit_log.dart';
import 'package:what_the_health/features/report_submission/models/outbreak_report.dart';
import 'package:what_the_health/features/report_submission/repository/mock_report_repository.dart';
import 'package:what_the_health/features/report_submission/viewmodel/report_viewmodel.dart';
import 'package:what_the_health/features/report_submission/views/audit_log_screen.dart';
import 'package:what_the_health/features/report_submission/views/report_history_screen.dart';
import 'package:what_the_health/features/report_submission/views/review_reports_screen.dart';

class _Reports extends ReportViewModel {
  _Reports() : super(MockReportRepository());
  @override
  List<OutbreakReport> get pendingReports => [
    for (final hidden in [true, false])
      OutbreakReport(
        id: hidden ? 'a' : 'b',
        userId: 'private-id',
        disease: hidden ? 'Dengue' : 'Malaria',
        reporterName: hidden ? 'PrivateName' : 'Amira',
        isAnonymous: hidden,
        symptoms: 'Fever',
        locationName: hidden ? 'Sibu' : 'Kuching',
        latitude: 1,
        longitude: 2,
        createdAt: DateTime.now(),
      ),
  ];
  @override
  List<OutbreakReport> get ownReports => [
    pendingReports.first,
    pendingReports.last.copyWith(
      status: ReportStatus.approved,
      reviewReason: 'Confirmed',
      reviewedAt: DateTime.now(),
    ),
  ];
}

Finder menuItem(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byType(CheckedPopupMenuItem<int>),
);

class _Location extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.denied;
  int prompts = 0;
  int requests = 0;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    prompts++;
    return permission;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    requests++;
    throw LocationServiceDisabledException();
  }
}

void main() {
  for (final width in [375.0, 1280.0]) {
    testWidgets('Role details and Dengue filter at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final date = DateTime(2026, 12, 18, 10);
      final role = AuditLog(
        id: 'role',
        reportId: 'target',
        action: 'role_changed',
        timestamp: date,
        performedBy: 'admin',
        actorName: 'Manager',
        targetName: 'Alex',
        fromRole: 'public',
        toRole: 'healthOfficer',
        reason: 'First line\nSecond line',
      );
      final log = AuditLog(
        id: 'review',
        reportId: 'old',
        action: 'approved',
        timestamp: date,
        performedBy: 'staff',
      );
      final approved = OutbreakReport(
        id: 'old',
        userId: '',
        disease: 'Dengue Fever',
        symptoms: '',
        latitude: 1,
        longitude: 2,
        createdAt: date,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuditLogList(logs: [role, log], approved: [approved]),
          ),
        ),
      );
      await tester.tap(find.text('P2O_202612181000'));
      await tester.pumpAndSettle();
      expect(find.text('Public → Health officer'), findsOneWidget);
      expect(find.textContaining('Second line'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All diseases'));
      await tester.pumpAndSettle();
      if (width < 500)
        expect(
          tester.getSize(menuItem('Dengue Fever')).width,
          closeTo(width - 32, 1),
        );
      await tester.tap(menuItem('Dengue Fever'));
      await tester.pumpAndSettle();
      expect(find.text('P2O_202612181000'), findsNothing);
      expect(find.text('Report old approved'), findsOneWidget);
    });
  }

  test('Report references use 24 hour local time', () {
    expect(
      diseaseCode('Dengue Fever', true, true, DateTime(2026, 12, 18, 22)),
      'DAI_202612182200',
    );
    expect(
      diseaseCode('Dengue Fever', false, false, DateTime(2026, 1, 8, 0, 3)),
      'DNT_202601080003',
    );
    expect(
      roleCode('public', 'healthOfficer', DateTime(2026, 12, 18, 10)),
      'P2O_202612181000',
    );
  });
  test('Anonymous preference follows the account on this device', () async {
    SharedPreferences.setMockInitialValues({});
    final vm = _Reports();
    addTearDown(vm.dispose);
    await vm.onLogin('first');
    vm.setAnonymous(true);
    await vm.onLogin('second');
    expect(vm.isAnonymous, false);
    await vm.onLogin('first');
    expect(vm.isAnonymous, true);
  });

  testWidgets(
    'Report form checks existing permission and never prompts on open',
    (tester) async {
      final old = GeolocatorPlatform.instance;
      final fake = _Location();
      GeolocatorPlatform.instance = fake;
      addTearDown(() => GeolocatorPlatform.instance = old);
      for (final granted in [false, true]) {
        fake.permission = granted
            ? LocationPermission.whileInUse
            : LocationPermission.denied;
        await tester.pumpWidget(
          ChangeNotifierProvider<ReportViewModel>(
            key: ValueKey(granted),
            create: (_) => _Reports(),
            child: const MaterialApp(home: ReportFormScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(fake.prompts, 0);
        expect(fake.requests, granted ? 1 : 0);
      }
    },
  );
  test('Custom range includes the entire final day in local time', () {
    final q = ReportQuery(
      '',
      null,
      null,
      DateTimeRange(start: DateTime(2026, 9, 30), end: DateTime(2026, 10, 2)),
    );
    expect(q.matches('', DateTime(2026, 9, 29, 23, 59), []), isFalse);
    expect(q.matches('', DateTime(2026, 9, 30), []), isTrue);
    expect(q.matches('', DateTime(2026, 10, 2, 23, 59, 59), []), isTrue);
    expect(q.matches('', DateTime(2026, 10, 3), []), isFalse);
    expect(q.matches('', null, []), isFalse);
  });
  testWidgets(
    'Audit opens review from a submission without exposing the original UID',
    (tester) async {
      final logs = [
        AuditLog(
          id: 's',
          reportId: 'a',
          action: 'submitted',
          isAnonymous: true,
          performedBy: 'private-id',
          timestamp: DateTime.now(),
        ),
        AuditLog(
          id: 'd',
          reportId: 'a',
          action: 'rejected',
          symptoms: 'Headache',
          reason: 'Duplicate',
          performedBy: 'officer',
          timestamp: DateTime.now(),
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AuditLogList(logs: logs)),
        ),
      );
      await tester.tap(find.text('Report a submitted'));
      await tester.pumpAndSettle();
      expect(find.text('Headache'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
      expect(find.textContaining('private-id'), findsNothing);
      expect(find.text('Location'), findsNothing);
      expect(find.text('Reason: Duplicate'), findsNWidgets(2));
    },
  );
  testWidgets('User expands reviewed report and can open custom calendar', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<ReportViewModel>(
        create: (_) => _Reports(),
        child: const MaterialApp(home: ReportHistoryScreen()),
      ),
    );
    await tester.tap(find.text('Malaria'));
    await tester.pumpAndSettle();
    expect(find.text('Reason: Confirmed'), findsOneWidget);
    await tester.tap(find.text('All dates'));
    await tester.pumpAndSettle();
    await tester.tap(menuItem('Custom range'));
    await tester.pumpAndSettle();
    expect(find.byType(DateRangePickerDialog), findsOneWidget);
  });

  testWidgets(
    'Officer opens a reviewed anonymous report with its private location',
    (tester) async {
      final vm = _Reports();
      addTearDown(vm.dispose);
      final report = vm.pendingReports.first.copyWith(
        status: ReportStatus.approved,
      );
      final log = AuditLog(
        id: 'decision',
        reportId: report.id,
        action: 'approved',
        performedBy: 'officer',
        timestamp: DateTime.now(),
        reason: 'Confirmed',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuditLogList(
              logs: [log],
              reports: [report],
              reportsOnly: true,
            ),
          ),
        ),
      );
      await tester.tap(find.textContaining('Report DAT_'));
      await tester.pumpAndSettle();
      expect(find.text('Reported by: Anonymous user'), findsOneWidget);
      expect(find.text('Sibu'), findsOneWidget);
      expect(find.textContaining('PrivateName'), findsNothing);
    },
  );

  for (final size in [const Size(375, 720), const Size(1280, 800)]) {
    testWidgets('Officer filters and anonymous identity at $size', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        ChangeNotifierProvider<ReportViewModel>(
          create: (_) => _Reports(),
          child: const MaterialApp(home: ReviewReportsScreen()),
        ),
      );
      expect(find.text('Reported by: Anonymous user'), findsOneWidget);
      expect(find.text('Reported by: Amira'), findsOneWidget);
      expect(find.textContaining('private-id'), findsNothing);
      for (final query in ['PrivateName', 'private-id']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(find.text('No matches'), findsOneWidget);
      }
      await tester.tap(find.byTooltip('Clear filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All diseases'));
      await tester.pumpAndSettle();
      await tester.tap(menuItem('Malaria'));
      await tester.pumpAndSettle();
      expect(find.text('Sibu'), findsNothing);
      expect(find.text('Kuching'), findsOneWidget);
    });
  }

  testWidgets('Report history combines search and status', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<ReportViewModel>(
        create: (_) => _Reports(),
        child: const MaterialApp(home: ReportHistoryScreen()),
      ),
    );
    await tester.tap(find.text('All statuses'));
    await tester.pumpAndSettle();
    expect(find.text('Queued'), findsNothing);
    await tester.tap(menuItem('Approved'));
    await tester.pumpAndSettle();
    expect(find.text('Dengue'), findsNothing);
    expect(find.text('Malaria'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sibu');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'KUChing fever');
    await tester.pumpAndSettle();
    expect(find.text('Malaria'), findsOneWidget);
  });

  testWidgets('Audit filters never index hidden identities or legacy UIDs', (
    tester,
  ) async {
    final logs = [
      for (final hidden in <bool?>[true, false, null])
        AuditLog(
          id: 'log$hidden',
          reportId: 'case$hidden',
          action: 'submitted',
          performedBy: 'private-id',
          isAnonymous: hidden,
          actorName: hidden == false ? 'Amira' : 'PrivateName',
          timestamp: DateTime.now().subtract(
            Duration(days: hidden == false ? 12 : 0),
          ),
        ),
      AuditLog(
        id: 'd',
        reportId: 'caseD',
        action: 'approved',
        performedBy: 'officer',
        timestamp: DateTime.now(),
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AuditLogList(logs: logs)),
      ),
    );
    expect(find.text('Anonymous user'), findsOneWidget);
    expect(find.text('Name unavailable'), findsOneWidget);
    expect(find.text('Amira'), findsOneWidget);
    await tester.tap(find.text('All actions'));
    await tester.pumpAndSettle();
    await tester.tap(menuItem('Submitted'));
    await tester.pumpAndSettle();
    expect(find.textContaining('caseD'), findsNothing);
    await tester.tap(find.text('All dates'));
    await tester.pumpAndSettle();
    await tester.tap(menuItem('Last 7 days'));
    await tester.pumpAndSettle();
    expect(find.text('Amira'), findsNothing);
    expect(find.text('Anonymous user'), findsOneWidget);
    for (final query in ['PrivateName', 'private-id']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      expect(find.text('No matches'), findsOneWidget);
    }
  });
}
