import 'package:what_the_health/features/auth/repository/auth_repository.dart';
import 'package:flutter/material.dart';

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:what_the_health/core/constants/app_preferences.dart';
import 'package:what_the_health/core/constants/app_theme.dart';
import 'package:what_the_health/features/auth/views/password_reset_screen.dart';
import 'package:what_the_health/features/auth/views/auth_flow.dart'
    show LoginScreen, RegisterScreen;
import 'package:what_the_health/core/widgets/wth_brand.dart';
import 'package:what_the_health/features/auth/models/user_model.dart';
import 'package:what_the_health/features/auth/repository/mock_auth_repository.dart';
import 'package:what_the_health/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:what_the_health/features/dashboard/views/main_shell.dart';
import 'package:what_the_health/features/report_submission/repository/mock_report_repository.dart';
import 'package:what_the_health/features/report_submission/viewmodel/report_viewmodel.dart';

class _RoleAccount extends MockAuthRepository {
  _RoleAccount(this.role);

  final UserRole role;

  @override
  Future<UserModel> login(String email, String password) async =>
      UserModel(id: 'account', name: 'Test user', email: email, role: role);
}

class _AwaitingEmail extends MockAuthRepository {
  int resends = 0;

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async => throw const EmailVerificationRequired();

  @override
  Future<void> resendVerificationEmail() async {
    resends++;
  }
}

void main() {
  testWidgets('registration requires verification and lets the user resend', (
    tester,
  ) async {
    final repo = _AwaitingEmail();
    final auth = AuthViewModel(repo);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(
          theme: appTheme(Brightness.light),
          home: const RegisterScreen(),
        ),
      ),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test user');
    await tester.enterText(fields.at(1), 'tester@outlook.com');
    await tester.enterText(fields.at(2), 'Example123!');
    await tester.enterText(fields.at(3), 'Example123!');
    await tester.ensureVisible(find.text('Register'));
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Verify email'), findsOneWidget);
    expect(auth.isLoggedIn, isFalse);

    await tester.tap(find.text('I verified my email'));
    await tester.pumpAndSettle();
    expect(find.text('Verify your email before continuing.'), findsOneWidget);

    await tester.tap(find.text('Resend verification email'));
    await tester.pumpAndSettle();
    expect(repo.resends, 1);
    expect(find.text('Verification email sent.'), findsOneWidget);
  });
  testWidgets('Register blocks a mistyped Gmail domain', (tester) async {
    final auth = AuthViewModel(MockAuthRepository());
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(
          theme: appTheme(Brightness.light),
          home: const RegisterScreen(),
        ),
      ),
    );

    expect(find.text('Username'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test user');
    await tester.enterText(fields.at(1), 'tester@gmil.com');
    await tester.enterText(fields.at(2), 'Example123!');
    await tester.enterText(fields.at(3), 'Example123!');
    await tester.ensureVisible(find.text('Register'));
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Use Gmail, Outlook, Hotmail, Live, Yahoo, Ymail, iCloud, or Me.',
      ),
      findsOneWidget,
    );
    expect(auth.isLoggedIn, isFalse);
    expect(auth.isLoading, isFalse);
  });

  testWidgets(
    'Android can swipe back from Register using the iOS edge gesture',
    (tester) async {
      final auth = AuthViewModel(_RoleAccount(UserRole.public));
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            theme: appTheme(Brightness.light),
            home: const LoginScreen(),
          ),
        ),
      );

      await tester.tap(find.text("Don't have an account? Register"));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
      await tester.dragFrom(const Offset(4, 250), const Offset(730, 0));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(RegisterScreen), findsNothing);
    },
  );
  testWidgets('account pages center the product name below the shield', (
    tester,
  ) async {
    final auth = AuthViewModel(_RoleAccount(UserRole.public));
    addTearDown(auth.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final page in [const RegisterScreen(), const PasswordResetScreen()]) {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            theme: appTheme(Brightness.light),
            darkTheme: appTheme(Brightness.dark),
            themeMode: ThemeMode.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child!,
            ),
            home: page,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final logo = tester.getCenter(find.byType(WthBrand));
      final name = tester.getCenter(find.text('What The Health'));
      expect(name.dx, closeTo(logo.dx, 1));
      expect(name.dy, greaterThan(logo.dy));
      expect(tester.takeException(), isNull);
    }
  });
  for (final role in [UserRole.healthOfficer, UserRole.admin]) {
    testWidgets('${role.name} sees role tools and can change appearance', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await SharedPreferences.getInstance();
      final settings = AppPreferences(storage);
      final auth = AuthViewModel(_RoleAccount(role));
      await auth.login('tester@example.com', 'password');
      final reports = ReportViewModel(MockReportRepository());
      addTearDown(settings.dispose);
      addTearDown(auth.dispose);
      addTearDown(reports.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: reports),
          ],
          child: Consumer<AppPreferences>(
            builder: (context, preferences, _) => MaterialApp(
              locale: preferences.locale,
              supportedLocales: AppPreferences.locales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: appTheme(Brightness.light),
              darkTheme: appTheme(Brightness.dark),
              themeMode: preferences.themeMode,
              home: const MainShell(),
            ),
          ),
        ),
      );

      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.byType(WthBrand), findsOneWidget);
      final appBar = find.byType(AppBar);
      final logo = find.descendant(of: appBar, matching: find.byType(WthBrand));
      final title = find.descendant(
        of: appBar,
        matching: find.text('Dashboard'),
      );
      expect(tester.getCenter(logo).dx, lessThan(tester.getCenter(title).dx));
      await tester.tap(
        find.text(role == UserRole.admin ? 'Admin tools' : 'Reviews'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Audit Trail'), findsOneWidget);
      expect(find.text('No submitted reports yet.'), findsNothing);
      expect(
        find.text('Review reports'),
        role == UserRole.healthOfficer ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Manage Users'),
        role == UserRole.admin ? findsOneWidget : findsNothing,
      );

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Change username'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  Updated name  ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(auth.currentUser!.name, 'Updated name');
      expect(find.text('Updated name'), findsOneWidget);

      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark').last);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(WthBrand))).brightness,
        Brightness.dark,
      );

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bahasa Melayu').last);
      await tester.pumpAndSettle();
      expect(find.text('Bahasa'), findsOneWidget);
      expect(find.text('Peta wabak'), findsOneWidget);

      await tester.tap(find.text('Bahasa Melayu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('简体中文').last);
      await tester.pumpAndSettle();
      expect(find.text('语言'), findsOneWidget);
      expect(find.text('疫情地图'), findsOneWidget);
      final restored = AppPreferences(storage);
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.locale.languageCode, 'zh');
      restored.dispose();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpAndSettle();
      expect(find.text('What The Health'), findsOneWidget);
      final collapse = find.byIcon(Icons.keyboard_double_arrow_left);
      expect(
        tester.getCenter(collapse).dx,
        greaterThan(tester.getCenter(find.text('What The Health')).dx),
      );
      await tester.tap(collapse);
      await tester.pumpAndSettle();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(500, 15));
      await mouse.moveTo(
        tester.getCenter(find.byIcon(Icons.health_and_safety).first),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.keyboard_double_arrow_right));
      await mouse.removePointer();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.history).first);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.byIcon(Icons.person_outline).first);
      await tester.pumpAndSettle();
      expect(find.text('语言'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
