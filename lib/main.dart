import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_preferences.dart';

import 'package:provider/provider.dart';

import 'core/constants/app_theme.dart';
import 'features/auth/models/user_model.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/auth/viewmodel/auth_viewmodel.dart';
import 'features/auth/views/auth_flow.dart';
import 'features/dashboard/views/main_shell.dart';
import 'features/notifications/viewmodel/proximity_viewmodel.dart';
import 'features/outbreak_map/repository/clinic_repository.dart';
import 'features/report_submission/repository/report_repository.dart';
import 'features/report_submission/viewmodel/report_viewmodel.dart';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'features/auth/repository/firebase_auth_repository.dart';
import 'features/report_submission/repository/firebase_report_repository.dart';
import 'features/outbreak_map/repository/firebase_clinic_repository.dart';
import 'features/auth/repository/firebase_user_admin_repository.dart';
import 'features/auth/repository/user_admin_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final preferences = AppPreferences(await SharedPreferences.getInstance());
  String languageCode() => preferences.locale.languageCode;

  final AuthRepository authRepo = FirebaseAuthRepository(
    languageCode: languageCode,
  ); // was MockAuthRepository()
  final ReportRepository reportRepo =
      FirebaseReportRepository(); // was MockReportRepository()
  final ClinicRepository clinicRepo =
      FirebaseClinicRepository(); // was OverpassClinicRepository()

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => preferences),
        Provider<ClinicRepository>.value(value: clinicRepo),
        ChangeNotifierProvider(create: (_) => AuthViewModel(authRepo)),
        ChangeNotifierProvider(
          create: (_) =>
              ReportViewModel(reportRepo, languageCode: languageCode),
        ),
        ChangeNotifierProvider(
          create: (_) => ProximityViewModel(languageCode: languageCode),
        ),
        Provider<UserAdminRepository>.value(
          value: FirebaseUserAdminRepository(),
        ),
      ],
      child: const WthApp(),
    ),
  );
}

class WthApp extends StatefulWidget {
  const WthApp({super.key});

  @override
  State<WthApp> createState() => _WthAppState();
}

class _WthAppState extends State<WthApp> {
  late final AppLifecycleListener _lifecycle;
  late final Future<UserModel?> _session;

  @override
  void initState() {
    super.initState();
    final reports = context.read<ReportViewModel>();
    final auth = context.read<AuthViewModel>();
    reports.setForeground(
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    );
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) =>
          reports.setForeground(state == AppLifecycleState.resumed),
    );
    _session = auth.restoreSession().then((user) {
      if (mounted && user != null) unawaited(reports.onLogin(user.id));
      return user;
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<AppPreferences>();
    return MaterialApp(
      title: 'What The Health',
      debugShowCheckedModeBanner: false,
      locale: preferences.locale,
      supportedLocales: AppPreferences.locales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: preferences.themeMode,
      scrollBehavior: const IosScrollBehavior(),
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      home: FutureBuilder<UserModel?>(
        future: _session,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return snapshot.data == null
              ? (context.read<AuthViewModel>().verificationPending
                    ? const VerifyEmailScreen()
                    : const LoginScreen())
              : const MainShell();
        },
      ),
    );
  }
}
