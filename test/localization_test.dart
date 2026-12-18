import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:what_the_health/core/constants/app_preferences.dart';
import 'package:what_the_health/core/widgets/custom_text_field.dart';
import 'package:what_the_health/features/notifications/viewmodel/proximity_viewmodel.dart';
import 'package:what_the_health/features/notifications/views/red_zone_banner.dart';
import 'package:what_the_health/features/report_submission/models/outbreak_report.dart';
import 'package:what_the_health/features/report_submission/repository/mock_report_repository.dart';
import 'package:what_the_health/features/report_submission/viewmodel/report_viewmodel.dart';

class _NearbyCases extends ProximityViewModel {
  _NearbyCases() {
    hasChecked = true;
    isInRedZone = true;
    nearbyCaseCount = 2;
  }

  @override
  Future<void> startMonitoring(
    List<OutbreakReport> Function() getCases,
  ) async {}

  void denyLocation() {
    errorMessage = 'Location permission is needed for Red Zone alerts';
    notifyListeners();
  }
}

void main() {
  testWidgets(
    'existing red zone warnings and errors change with the language',
    (tester) async {
      final locale = ValueNotifier(const Locale('en'));
      final proximity = _NearbyCases();
      final reports = ReportViewModel(MockReportRepository());
      await reports.loadAll();
      addTearDown(locale.dispose);
      addTearDown(proximity.dispose);
      addTearDown(reports.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ProximityViewModel>.value(value: proximity),
            ChangeNotifierProvider.value(value: reports),
          ],
          child: ValueListenableBuilder(
            valueListenable: locale,
            builder: (_, value, home) => MaterialApp(
              locale: value,
              supportedLocales: AppPreferences.locales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: home,
            ),
            child: const Scaffold(body: RedZoneBanner()),
          ),
        ),
      );
      expect(find.text('Red Zone: you are near an outbreak'), findsOneWidget);

      locale.value = const Locale('ms');
      await tester.pumpAndSettle();
      expect(
        find.text('Zon Merah: Anda berada berhampiran kawasan wabak'),
        findsOneWidget,
      );
      expect(find.textContaining('2 kes disahkan'), findsOneWidget);
      expect(find.byTooltip('Semak sekarang'), findsOneWidget);

      locale.value = const Locale('zh');
      await tester.pumpAndSettle();
      expect(find.text('红色警戒区：你附近有疫情'), findsOneWidget);
      expect(find.textContaining('1 公里内有 2 例已核实病例'), findsOneWidget);
      expect(find.byTooltip('立即检查'), findsOneWidget);

      proximity.denyLocation();
      await tester.pumpAndSettle();
      expect(find.text('红色警戒区提醒需要定位权限'), findsOneWidget);
      locale.value = const Locale('en');
      await tester.pumpAndSettle();
      expect(
        find.text('Location permission is needed for Red Zone alerts'),
        findsOneWidget,
      );
    },
  );

  testWidgets('an existing validation error translates without resubmitting', (
    tester,
  ) async {
    final locale = ValueNotifier(const Locale('en'));
    final controller = TextEditingController();
    final form = GlobalKey<FormState>();
    addTearDown(locale.dispose);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: locale,
        builder: (_, value, home) => MaterialApp(
          locale: value,
          supportedLocales: AppPreferences.locales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: home,
        ),
        child: Scaffold(
          body: Form(
            key: form,
            child: CustomTextField(
              label: 'Email',
              controller: controller,
              validator: (_) => 'Enter your email',
            ),
          ),
        ),
      ),
    );

    form.currentState!.validate();
    await tester.pumpAndSettle();
    expect(find.text('Enter your email'), findsOneWidget);
    locale.value = const Locale('zh');
    await tester.pumpAndSettle();
    expect(find.text('请输入邮箱'), findsOneWidget);
  });
}
