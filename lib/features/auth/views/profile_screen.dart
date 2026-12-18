import '../../../core/constants/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoSwitch;

import '../../../core/widgets/ios_widgets.dart';
import '../../../core/constants/app_theme.dart' show iosRoute;

import 'package:provider/provider.dart';

import '../../../core/database/local_db.dart';
import '../../../core/constants/app_preferences.dart';
import '../../report_submission/viewmodel/report_viewmodel.dart';
import 'login_screen.dart';
import '../../notifications/viewmodel/local_notification_service.dart';
import '../models/user_model.dart';
import '../repository/auth_repository.dart';
import '../viewmodel/auth_viewmodel.dart';
import 'change_password_screen.dart';

class _EditName extends StatefulWidget {
  const _EditName(this.name);
  final String name;

  @override
  State<_EditName> createState() => _EditNameState();
}

class _EditNameState extends State<_EditName> {
  late final _name = TextEditingController(text: widget.name);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AuthViewModel>().changeDisplayName(_name.text);
      if (mounted) Navigator.pop(context);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Could not change your name. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Tr('Change username'),
    content: TextField(
      controller: _name,
      enabled: !_saving,
      autofocus: true,
      maxLength: 50,
      onSubmitted: (_) => _save(),
      decoration: InputDecoration(
        labelText: tr(context, 'Full name'),
        errorText: _error == null ? null : tr(context, _error!),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Tr('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Tr(_saving ? 'Saving…' : 'Save'),
      ),
    ],
  );
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _localDb = LocalDb();
  bool? _reviewAlerts;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final userId = context.read<AuthViewModel>().currentUser?.id;
    if (userId != null) _loadPreference(userId);
  }

  Future<void> _loadPreference(String userId) async {
    try {
      final enabled = await _localDb.reviewAlertsEnabled(userId);
      if (mounted) setState(() => _reviewAlerts = enabled);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load your notification setting.');
      }
    }
  }

  Future<void> _setReviewAlerts(String userId, bool enabled) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _localDb.setReviewAlertsEnabled(userId, enabled);
      if (!mounted) return;
      setState(() => _reviewAlerts = enabled);
      if (enabled) await LocalNotificationService.init();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not update report alerts on this device.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final reports = context.read<ReportViewModel>();
    try {
      await context.read<AuthViewModel>().logout();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Tr('Could not sign out. Try again.')),
      );
      return;
    }
    if (!mounted) return;
    reports.clear();
    Navigator.of(context)
        .pushAndRemoveUntil(iosRoute(const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().currentUser;
    final preferences = context.watch<AppPreferences>();
    final account = <Widget>[
      if (user != null) ...[
        IosCard(
          child: Column(
            children: [
              ListTile(
                leading: const HealthSymbol(Icons.person_outline),
                title: Text(user.name.isEmpty ? user.email : user.name),
                subtitle: Text(user.email),
                trailing: IconButton(
                  tooltip: tr(context, 'Change username'),
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => _EditName(user.name),
                  ),
                ),
              ),
              const Divider(height: 1, indent: 70),
              ListTile(
                leading: HealthSymbol(
                  Icons.badge_outlined,
                  color: Theme.of(context).colorScheme.tertiary,
                ),
                title: const Tr('Account role'),
                subtitle: Tr(switch (user.role) {
                  UserRole.public => 'Public',
                  UserRole.healthOfficer => 'Health officer',
                  UserRole.admin => 'Administrator',
                }),
              ),
            ],
          ),
        ),
      ],
    ];
    final settings = <Widget>[
      IosCard(
        child: Column(
          children: [
            IosPicker<ThemeMode>(
              icon: Icons.palette_outlined,
              title: tr(context, 'Theme'),
              value: preferences.themeMode,
              options: {
                ThemeMode.light: tr(context, 'Light'),
                ThemeMode.dark: tr(context, 'Dark'),
                ThemeMode.system: tr(context, 'System'),
              },
              onSelected: preferences.setTheme,
            ),
            const Divider(height: 1, indent: 70),
            IosPicker<String>(
              icon: Icons.language,
              title: tr(context, 'Language'),
              value: preferences.locale.languageCode,
              options: AppPreferences.languages,
              onSelected: preferences.setLanguage,
            ),
          ],
        ),
      ),
      if (user != null && LocalNotificationService.supportsDeviceAlerts)
        IosCard(
          child: ListTile(
            leading: const HealthSymbol(Icons.notifications_outlined),
            title: const Tr('Report review alerts'),
            subtitle: const Tr(
              'Get device alerts for approvals and rejections. Results are always available in My reports.',
            ),
            trailing: CupertinoSwitch(
              value: _reviewAlerts ?? false,
              onChanged: _reviewAlerts == null || _saving
                  ? null
                  : (value) => _setReviewAlerts(user.id, value),
            ),
          ),
        ),
    ];
    return Scaffold(
      backgroundColor: widget.embedded ? Colors.transparent : null,
      appBar: widget.embedded
          ? null
          : AppBar(title: const Tr('Profile & settings')),
      body: user == null
          ? const Center(child: Tr('Sign in to view your profile.'))
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.paddingOf(context).bottom + 16,
              ),
              children: [
                if (MediaQuery.sizeOf(context).width >= 1024)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Column(children: account)),
                      const SizedBox(width: 20),
                      Expanded(child: Column(children: settings)),
                    ],
                  )
                else ...[
                  ...account,
                  ...settings,
                ],
                IosCard(
                  onPressed: () =>
                      Navigator.of(context)
                          .push(iosRoute(const ChangePasswordScreen())),
                  child: const ListTile(
                    leading: Icon(Icons.lock_reset),
                    title: Tr('Change password'),
                    trailing: Icon(Icons.chevron_right),
                  ),
                ),
                IosCard(
                  onPressed: _signOut,
                  child: ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Tr('Sign out'),
                  ),
                ),
                if (_error != null)
                  Text(
                    tr(context, _error!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
    );
  }
}
