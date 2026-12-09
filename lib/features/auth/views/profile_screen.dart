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
import '../viewmodel/auth_viewmodel.dart';
import 'password_reset_screen.dart';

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
                IosCard(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(user.name.isEmpty ? user.email : user.name),
                        subtitle: Text(user.email),
                      ),
                      ListTile(
                        leading: const Icon(Icons.badge_outlined),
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
                IosCard(
                  onPressed: () => Navigator.of(context).push(
                    iosRoute(
                      PasswordResetScreen(
                        initialEmail: user.email,
                        fromTint: AmbientTint.profile,
                      ),
                    ),
                  ),
                  child: const ListTile(
                    leading: Icon(Icons.lock_reset),
                    title: Tr('Reset password'),
                    trailing: Icon(Icons.chevron_right),
                  ),
                ),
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
                if (LocalNotificationService.supportsDeviceAlerts)
                  IosCard(
                    child: ListTile(
                      leading: const Icon(Icons.notifications_outlined),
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
                IosCard(
                  onPressed: _signOut,
                  child: ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Tr('Sign out'),
                  ),
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
    );
  }
}
