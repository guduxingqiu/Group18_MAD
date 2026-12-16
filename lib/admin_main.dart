import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_strings.dart';
import 'core/widgets/wth_brand.dart';
import 'features/auth/models/user_model.dart';
import 'features/auth/repository/firebase_auth_repository.dart';
import 'features/auth/repository/firebase_user_admin_repository.dart';
import 'features/auth/repository/user_admin_repository.dart';
import 'features/auth/viewmodel/auth_viewmodel.dart';
import 'features/auth/views/manage_users_screen.dart';
import 'features/report_submission/models/audit_log.dart';
import 'features/report_submission/repository/firebase_report_repository.dart';
import 'features/report_submission/repository/report_repository.dart';
import 'features/report_submission/views/audit_log_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(FirebaseAuthRepository()),
        ),
        Provider<UserAdminRepository>(
          create: (_) => FirebaseUserAdminRepository(),
        ),
        Provider<ReportRepository>(create: (_) => FirebaseReportRepository()),
      ],
      child: const AdminApp(),
    ),
  );
}

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  late final Future<UserModel?> _session;

  @override
  void initState() {
    super.initState();
    _session = context.read<AuthViewModel>().restoreSession();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'What The Health Admin',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF174C99),
      scaffoldBackgroundColor: const Color(0xFFF2F5FA),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: FutureBuilder<UserModel?>(
      future: _session,
      builder: (context, snapshot) =>
          snapshot.connectionState == ConnectionState.done
          ? const _AdminGate()
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
  );
}

class _AdminGate extends StatelessWidget {
  const _AdminGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.currentUser;
    if (user?.role == UserRole.admin) {
      return _AdminWorkspace(key: ValueKey(user!.id), email: user.email);
    }
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: WthBrand(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'What The Health',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Administration',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 24),
                    if (user != null || auth.verificationPending) ...[
                      Text(
                        auth.verificationPending
                            ? 'Verify your email in the main app before signing in here.'
                            : 'This panel requires an administrator account.',
                      ),
                      const SizedBox(height: 16),
                      const _SignOut(label: 'Use another account'),
                    ] else
                      const _AdminLogin(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminLogin extends StatefulWidget {
  const _AdminLogin();

  @override
  State<_AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<_AdminLogin> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final auth = context.read<AuthViewModel>();
    if (auth.isLoading || !_form.currentState!.validate()) return;
    auth.login(_email.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              keyboardType: TextInputType.emailAddress,
              validator: (value) => value?.contains('@') == true
                  ? null
                  : 'Enter a valid email address',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              decoration: const InputDecoration(labelText: 'Password'),
              autofillHints: const [AutofillHints.password],
              obscureText: true,
              validator: (value) =>
                  (value ?? '').isEmpty ? 'Enter your password' : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (auth.errorMessage case final String message)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(liveRegion: true, child: Tr(message)),
              ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: auth.isLoading ? null : _submit,
              child: Text(auth.isLoading ? 'Signing in…' : 'Sign in'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminWorkspace extends StatefulWidget {
  const _AdminWorkspace({super.key, required this.email});

  final String email;

  @override
  State<_AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<_AdminWorkspace> {
  int _selection = 0;
  static const _titles = ['Manage Users', 'Audit Trail'];
  static const _icons = [Icons.group_outlined, Icons.history_outlined];

  void _select(int value) => setState(() => _selection = value);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _layout(context, constraints.maxWidth >= 760),
  );

  Widget _layout(BuildContext context, bool wide) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('What The Health Admin'),
        backgroundColor: const Color(0xFF142A4B),
        foregroundColor: Colors.white,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: _SignOut(foregroundColor: Colors.white),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _selection,
              onDestinationSelected: _select,
              destinations: [
                for (var i = 0; i < _titles.length; i++)
                  NavigationDestination(
                    icon: Icon(_icons[i]),
                    label: _titles[i],
                  ),
              ],
            ),
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              extended: true,
              minExtendedWidth: 205,
              backgroundColor: colors.surface,
              selectedIndex: _selection,
              onDestinationSelected: _select,
              destinations: [
                for (var i = 0; i < _titles.length; i++)
                  NavigationRailDestination(
                    icon: Icon(_icons[i]),
                    label: Text(_titles[i]),
                  ),
              ],
            ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: Padding(
                  padding: EdgeInsets.all(wide ? 28 : 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _titles[_selection],
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(widget.email, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          elevation: 0,
                          child: _selection == 0
                              ? const ManageUsersScreen(embedded: true)
                              : const _AdminAudit(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignOut extends StatelessWidget {
  const _SignOut({this.label = 'Sign out', this.foregroundColor});

  final String label;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(foregroundColor: foregroundColor),
    onPressed: () async {
      try {
        await context.read<AuthViewModel>().logout();
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not sign out. Try again.')),
        );
      }
    },
    child: Text(label),
  );
}

class _AdminAudit extends StatefulWidget {
  const _AdminAudit();

  @override
  State<_AdminAudit> createState() => _AdminAuditState();
}

class _AdminAuditState extends State<_AdminAudit> {
  late Future<List<AuditLog>> _logs;

  @override
  void initState() {
    super.initState();
    _logs = context.read<ReportRepository>().fetchAuditLogs();
  }

  void _refresh() => setState(() {
    _logs = context.read<ReportRepository>().fetchAuditLogs();
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<List<AuditLog>>(
    future: _logs,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load the audit trail.'),
              TextButton(onPressed: _refresh, child: const Text('Try again')),
            ],
          ),
        );
      }
      return Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: TextButton.icon(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh activity'),
              ),
            ),
          ),
          Expanded(child: AuditLogList(logs: snapshot.data ?? const [])),
        ],
      );
    },
  );
}
