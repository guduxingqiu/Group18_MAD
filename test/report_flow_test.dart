import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:what_the_health/core/database/local_db.dart';
import 'package:what_the_health/core/database/pending_report_queue.dart';
import 'package:what_the_health/features/report_submission/models/outbreak_report.dart';
import 'package:what_the_health/features/report_submission/repository/mock_report_repository.dart';
import 'package:what_the_health/features/report_submission/repository/report_repository.dart';
import 'package:what_the_health/features/report_submission/viewmodel/report_viewmodel.dart';

class _FailingIdRepository extends MockReportRepository {
  @override
  String newReportId() => throw StateError('Could not allocate a report ID');
}

class _StreamingReportRepository extends MockReportRepository {
  final updates = StreamController<OwnReportSnapshot>();

  @override
  Stream<OwnReportSnapshot> watchOwnReports(String userId) => updates.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ReportViewModel> makeVm() async {
    final vm = ReportViewModel(MockReportRepository());
    await vm.onLogin('u1');
    return vm;
  }

  void fillForm(ReportViewModel vm) {
    vm.setDisease('Dengue Fever');
    vm.latitude = 2.2964;
    vm.longitude = 111.8917;
  }

  test('submitting without a disease or location is rejected', () async {
    final vm = await makeVm();
    final ok = await vm.submitReport(
      userId: 'u1',
      symptoms: 'fever and headache',
    );
    expect(ok, isFalse);
    expect(vm.errorMessage, isNotNull);
    expect(vm.reports, isEmpty);
  });

  test(
    'a submitted report is pending and creates a "submitted" audit entry',
    () async {
      final vm = await makeVm();
      fillForm(vm);
      final ok = await vm.submitReport(
        userId: 'u1',
        symptoms: 'fever and headache',
      );

      expect(ok, isTrue);
      expect(vm.pendingReports.length, 1);
      expect(vm.approvedReports, isEmpty);
      expect(vm.auditLogs.map((l) => l.action), ['submitted']);
      expect(vm.selectedDisease, isNull); // form was reset
    },
  );

  test('approving moves the report to verified and is audited', () async {
    final vm = await makeVm();
    fillForm(vm);
    await vm.submitReport(userId: 'u1', symptoms: 'fever and headache');

    final id = vm.pendingReports.first.id;
    await vm.reviewReport(
      reportId: id,
      officerId: 'o1',
      approve: true,
      reason: 'confirmed',
    );

    expect(vm.pendingReports, isEmpty);
    expect(vm.approvedReports.length, 1);
    expect(vm.approvedReports.first.status, ReportStatus.approved);
    expect(vm.auditLogs.map((l) => l.action), ['submitted', 'approved']);
    expect(vm.auditLogs.last.performedBy, 'o1');
    expect(vm.approvedByDisease, {'Dengue Fever': 1});
  });

  test('clear() removes all data (used on logout)', () async {
    final vm = await makeVm();
    fillForm(vm);
    await vm.submitReport(userId: 'u1', symptoms: 'fever and headache');
    vm.clear();

    expect(vm.reports, isEmpty);
    expect(vm.auditLogs, isEmpty);
    expect(vm.pendingCount, 0);
  });

  test('offline queue stores per user, caps at 5, and removes items', () async {
    final q = PendingReportQueue();
    PendingReport make(String id, String user) => PendingReport(
      id: id,
      userId: user,
      disease: 'Dengue Fever',
      symptoms: 'fever and headache',
      latitude: 2.29,
      longitude: 111.83,
      isAnonymous: false,
    );

    for (var i = 0; i < 5; i++) {
      expect(await q.add(make('a$i', 'u1')), isTrue);
    }
    expect(await q.add(make('a5', 'u1')), isFalse); // sixth is refused
    expect(await q.add(make('b0', 'u2')), isTrue); // other user is unaffected
    expect((await q.forUser('u1')).length, 5);

    await q.remove('a0');
    expect((await q.forUser('u1')).length, 4);
  });

  test('concurrent queue updates preserve both reports', () async {
    PendingReport make(String id) => PendingReport(
      id: id,
      userId: 'u1',
      disease: 'Dengue Fever',
      symptoms: 'fever',
      latitude: 2.29,
      longitude: 111.83,
      isAnonymous: false,
    );

    final queue = PendingReportQueue();
    final otherQueue = PendingReportQueue();
    await Future.wait([queue.add(make('a')), otherQueue.add(make('b'))]);
    expect((await queue.forUser('u1')).map((report) => report.id), ['a', 'b']);

    await Future.wait([queue.remove('a'), otherQueue.add(make('c'))]);
    expect((await queue.forUser('u1')).map((report) => report.id), ['b', 'c']);
  });

  test(
    'submission failure restores the form and preserves the draft',
    () async {
      final vm = ReportViewModel(_FailingIdRepository());
      await vm.onLogin('u1');
      fillForm(vm);

      expect(await vm.submitReport(userId: 'u1', symptoms: 'fever'), isFalse);
      expect(vm.isSubmitting, isFalse);
      expect(vm.errorMessage, isNotNull);
      expect(vm.selectedDisease, 'Dengue Fever');

      vm.clear();
      expect(vm.selectedDisease, isNull);
      expect(vm.latitude, isNull);
    },
  );

  test('an existing offline report appears in history and syncs under its original ID', () async {
    // Seed the older format before the queuedAt field was introduced.
    SharedPreferences.setMockInitialValues({
      'pending_reports_v1':
          '[{"id":"old-id","userId":"u1","disease":"Dengue Fever",'
          '"symptoms":"fever","latitude":2.29,"longitude":111.83,"isAnonymous":true}]',
    });
    final repo = MockReportRepository();
    final vm = ReportViewModel(repo);
    addTearDown(vm.dispose);
    final signingIn = vm.onLogin('u1');
    await Future<void>.delayed(Duration.zero);
    expect(vm.unsentReports.single.id, 'old-id');
    expect(vm.unsentReports.single.queuedAt, isNull);
    await signingIn;

    expect(vm.unsentReports, isEmpty);
    expect(vm.ownReports.single.id, 'old-id');
    expect(vm.ownReports.single.isAnonymous, isTrue);
    expect((await repo.fetchAuditLogs()).length, 1);

    vm.clear();
    await vm.onLogin('u2');
    expect(vm.ownReports, isEmpty);
    expect(vm.unsentReports, isEmpty);
  });

  test(
    'decision delivery and alert preferences are scoped to an account',
    () async {
      const db = LocalDb();
      expect(await db.reviewAlertsEnabled('u1'), isTrue);

      await db.setReviewAlertsEnabled('u1', false);
      await db.saveDeliveredReviews('u1', {'report-id:rejected'});

      expect(await db.reviewAlertsEnabled('u1'), isFalse);
      expect(await db.reviewAlertsEnabled('u2'), isTrue);
      expect(await db.deliveredReviews('u1'), {'report-id:rejected'});
      expect(await db.deliveredReviews('u2'), isEmpty);
    },
  );

  test(
    'only server-confirmed review decisions notify, once per report',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final notificationBodies = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'show') {
          notificationBodies.add(call.arguments['body'] as String);
          return null;
        }
        return true;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
      });

      final repo = _StreamingReportRepository();
      var language = 'en';
      final vm = ReportViewModel(repo, languageCode: () => language);
      addTearDown(() async {
        vm.dispose();
        await repo.updates.close();
      });
      await vm.onLogin('u1');

      final approved = OutbreakReport(
        id: 'approved-report',
        userId: 'u1',
        disease: 'Dengue Fever',
        symptoms: 'fever',
        latitude: 2.29,
        longitude: 111.83,
        status: ReportStatus.approved,
        createdAt: DateTime.utc(2026, 11, 26),
      );
      final rejected = OutbreakReport(
        id: 'rejected-report',
        userId: 'u1',
        disease: 'Dengue Fever',
        symptoms: 'fever',
        latitude: 2.29,
        longitude: 111.83,
        status: ReportStatus.rejected,
        createdAt: DateTime.utc(2026, 11, 27),
      );

      repo.updates.add((reports: [approved], fromServer: false));
      await pumpEventQueue();
      expect(vm.ownReports.single.status, ReportStatus.approved);
      expect(notificationBodies, isEmpty);

      final confirmed = (reports: [approved, rejected], fromServer: true);
      repo.updates.add(confirmed);
      repo.updates.add(confirmed);
      await pumpEventQueue();
      expect(vm.ownReports.map((report) => report.status), [
        ReportStatus.rejected,
        ReportStatus.approved,
      ]);
      expect(notificationBodies.single, contains('1 approved, 1 rejected'));

      language = 'zh';
      repo.updates.add((
        reports: [
          approved,
          rejected.copyWith(status: ReportStatus.approved),
        ],
        fromServer: true,
      ));
      await pumpEventQueue();
      expect(notificationBodies.last, '1 份已批准。请打开“我的报告”查看结果。');
    },
  );

  test('an OutbreakReport survives a JSON round trip', () {
    final r = OutbreakReport(
      id: 'r1',
      userId: 'u1',
      disease: 'Tuberculosis (TB)',
      symptoms: 'cough for three weeks',
      latitude: 2.29,
      longitude: 111.83,
      locationName: 'Sibu',
      isAnonymous: true,
      createdAt: DateTime.utc(2026, 11, 26, 8, 30),
    );
    final back = OutbreakReport.fromJson(r.toJson());

    expect(back.id, 'r1');
    expect(back.disease, 'Tuberculosis (TB)');
    expect(back.isAnonymous, isTrue);
    expect(back.status, ReportStatus.pending);
    expect(back.createdAt, r.createdAt);
  });
}
