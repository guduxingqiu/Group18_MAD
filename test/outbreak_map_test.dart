import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:what_the_health/core/utils/area_utils.dart';
import 'package:what_the_health/features/auth/models/user_model.dart';
import 'package:what_the_health/features/auth/repository/mock_auth_repository.dart';
import 'package:what_the_health/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:what_the_health/features/notifications/views/red_zone_banner.dart';
import 'package:what_the_health/features/notifications/viewmodel/proximity_viewmodel.dart';
import 'package:what_the_health/features/outbreak_map/views/outbreak_map_screen.dart';
import 'package:what_the_health/features/report_submission/models/outbreak_report.dart';
import 'package:what_the_health/features/report_submission/repository/mock_report_repository.dart';
import 'package:what_the_health/features/report_submission/repository/report_repository.dart';
import 'package:what_the_health/features/report_submission/viewmodel/report_viewmodel.dart';

class _Session extends AuthViewModel {
  _Session(this.role) : super(MockAuthRepository());
  final UserRole role;
  @override
  UserModel get currentUser =>
      UserModel(id: 'viewer', name: 'Test', email: '', role: role);
}

class _Cases extends ReportViewModel {
  _Cases() : super(MockReportRepository());
  final cases = <OutbreakReport>[];
  @override
  bool get hasLoadedCases => cases.isNotEmpty;
  @override
  List<OutbreakReport> get approvedReports => List.unmodifiable(cases);
  void loadCases() {
    for (final disease in ['Dengue Fever', 'Tuberculosis (TB)']) {
      cases.add(
        OutbreakReport(
          id: disease,
          userId: '',
          disease: disease,
          symptoms: '',
          latitude: 3.142,
          longitude: 101.692,
          createdAt: DateTime(2026),
          status: ReportStatus.approved,
        ),
      );
    }
    notifyListeners();
  }
}

class _CaseSource extends MockReportRepository {
  bool offline = false;
  @override
  Future<List<OutbreakReport>> fetchApprovedCases() async {
    if (offline) throw const ReportException('Could not load reports');
    return (_Cases()..loadCases()).cases;
  }
}

class _Monitor extends ProximityViewModel {
  final counts = <int>[];
  @override
  Future<void> startMonitoring(List<OutbreakReport> Function() getCases) async {
    counts.add(getCases().length);
  }
}

void main() {
  testWidgets(
    'No all-clear before the first verified case result or on error',
    (tester) async {
      final source = _CaseSource()..offline = true;
      final reports = ReportViewModel(source);
      final monitor = _Monitor();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ReportViewModel>(create: (_) => reports),
            ChangeNotifierProvider<ProximityViewModel>(create: (_) => monitor),
          ],
          child: const MaterialApp(home: Scaffold(body: RedZoneBanner())),
        ),
      );
      expect(find.text('Loading reports…'), findsOneWidget);
      expect(monitor.counts, isEmpty);
      await reports.loadAll();
      await tester.pump();
      expect(find.text('Red Zone check unavailable'), findsOneWidget);
      expect(monitor.counts, isEmpty);
      source.offline = false;
      await tester.tap(find.byTooltip('Check now'));
      await tester.pump();
      expect(monitor.counts, [2]);
      await reports.loadAll();
      await tester.pump();
      expect(monitor.counts, [2, 2]);
    },
  );

  for (final role in UserRole.values) {
    testWidgets(
      '$role keeps one 1 km ring per location during pan, zoom and filtering',
      (tester) async {
        final cases = _Cases();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthViewModel>(
                create: (_) => _Session(role),
              ),
              ChangeNotifierProvider<ReportViewModel>(create: (_) => cases),
            ],
            child: const MaterialApp(home: OutbreakMapScreen()),
          ),
        );
        await tester.pump();
        final map = find.byType(FlutterMap);
        final controller = tester.widget<FlutterMap>(map).mapController!;
        final expected = role == UserRole.healthOfficer
            ? const LatLng(3.142, 101.692)
            : areaCenter(3.142, 101.692);
        void checkRing() {
          final layer = tester.widget<CircleLayer>(
            find.byWidgetPredicate((w) => w is CircleLayer),
          );
          expect(layer.circles, hasLength(1));
          final circle = layer.circles.single;
          expect(circle.point, expected);
          expect(circle.radius, 1000);
          expect(circle.useRadiusInMeter, isTrue);
          expect(find.text('1 km radius'), findsOneWidget);
        }

        cases.loadCases();
        await tester.pump();
        await tester.pump();
        expect(controller.camera.center, expected);
        checkRing();
        final gesture = await tester.startGesture(
          tester.getCenter(map) + const Offset(82, 0),
        );
        await gesture.moveBy(const Offset(50, 30));
        await tester.pump();
        await gesture.moveBy(const Offset(24, 20));
        await tester.pump();
        expect(controller.camera.center, isNot(expected));
        checkRing();
        await gesture.up();
        await tester.pump();
        await tester.tap(find.byTooltip('Zoom in'));
        await tester.pump();
        checkRing();
        await tester.tap(find.byTooltip('Fit cases'));
        await tester.pump();
        expect(controller.camera.center, expected);
        await tester.tap(find.text('Dengue Fever'));
        await tester.pump();
        checkRing();
        await tester.tap(find.text('Leptospirosis'));
        await tester.pump();
        expect(find.text('1 km radius'), findsNothing);
        await tester.tap(find.text('All diseases'));
        await tester.pump();
        checkRing();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      },
    );
  }
}
