import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'desktop_workspace.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/ios_widgets.dart';
import '../../../core/constants/app_theme.dart';

import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/wth_brand.dart';
import '../../auth/models/user_model.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';
import '../../auth/views/manage_users_screen.dart';
import '../../auth/views/profile_screen.dart';
import '../../notifications/views/red_zone_banner.dart';
import '../../outbreak_map/views/outbreak_map_screen.dart';
import '../../report_submission/viewmodel/report_viewmodel.dart';
import '../../report_submission/views/audit_log_screen.dart';
import '../../report_submission/views/report_form_screen.dart';
import '../../report_submission/views/report_history_screen.dart';
import '../../report_submission/views/review_reports_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _titles = ['Dashboard', 'Outbreak map', 'My reports', 'Profile'];
  static const _icons = [
    Icons.dashboard_outlined,
    Icons.map_outlined,
    Icons.assignment_outlined,
    Icons.person_outline,
  ];

  int _tab = 0;
  int? _outgoing;
  String? _requestedDisease;
  final _visited = {0};

  void _selectTab(int index, {String? disease}) {
    if (index == _tab) return;
    setState(() {
      if (disease != null) _requestedDisease = disease;
      _outgoing = kIsWeb || MediaQuery.disableAnimationsOf(context)
          ? null
          : _tab;
      _tab = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final colors = Theme.of(context).colorScheme;
    final role = context.watch<AuthViewModel>().currentUser?.role;
    if (size.width >= 1024 && size.height >= 540 && role != null) {
      return DesktopWorkspace(key: ValueKey(role), role: role);
    }
    final duration = kIsWeb || MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);
    final staff = role == UserRole.healthOfficer || role == UserRole.admin;
    final titles = [..._titles];
    final icons = [..._icons];
    if (role == UserRole.healthOfficer) {
      titles[2] = 'Reviews';
      icons[2] = Icons.fact_check_outlined;
    } else if (role == UserRole.admin) {
      titles[2] = 'Admin tools';
      icons[2] = Icons.admin_panel_settings_outlined;
    }
    final pages = [
      _Overview(onDisease: (disease) => _selectTab(1, disease: disease)),
      OutbreakMapScreen(
        key: ValueKey(_requestedDisease),
        embedded: true,
        initialDisease: _requestedDisease ?? '',
      ),
      if (staff)
        SafeArea(
          top: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _ReportTools(role: role),
              ),
            ),
          ),
        )
      else
        ReportHistoryScreen(embedded: true, tools: _ReportTools(role: role)),
      const ProfileScreen(embedded: true),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const WthBrand(),
            const SizedBox(width: 12),
            Expanded(
              child: Tr(
                titles[_tab],
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
      ),
      extendBody: true,
      body: AnimatedAmbientBackground(
        tint: AmbientTint.values[_tab],
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (var index = 0; index < pages.length; index++)
              if (_visited.contains(index) &&
                  !(kIsWeb && index == 1 && _tab != 1))
                Offstage(
                  offstage: index != _tab && index != _outgoing,
                  child: TickerMode(
                    enabled: index == _tab || index == _outgoing,
                    child: ExcludeSemantics(
                      excluding: index != _tab,
                      child: IgnorePointer(
                        ignoring: index != _tab,
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey(index),
                          tween: Tween(
                            begin: index == 0 && _outgoing == null ? 1 : 0,
                            end: index == _tab ? 1 : 0,
                          ),
                          duration: duration,
                          curve: Curves.easeInOutCubic,
                          onEnd: () {
                            if (_outgoing == index)
                              setState(() => _outgoing = null);
                          },
                          builder: (context, value, child) => Opacity(
                            opacity: value,
                            child: Transform.scale(
                              scale: duration == Duration.zero
                                  ? 1
                                  : 0.98 + 0.02 * value,
                              child: child,
                            ),
                          ),
                          child: index == 1
                              ? SafeArea(top: false, child: pages[index])
                              : pages[index],
                        ),
                      ),
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(36),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors.surface.withValues(alpha: 0.88),
                    colors.surface.withValues(alpha: 0.78),
                  ],
                ),
                borderRadius: BorderRadius.circular(36),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.65),
                ),
              ),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned.fill(
                    top: 5,
                    bottom: 5,
                    child: IgnorePointer(
                      child: AnimatedAlign(
                        duration: duration,
                        curve: Curves.easeInOutCubic,
                        alignment: Alignment(
                          -1 + 2 * _tab / (_titles.length - 1),
                          -1,
                        ),
                        child: FractionallySizedBox(
                          widthFactor: 0.25,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Container(
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  NavigationBar(
                    indicatorColor: Colors.transparent,
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    height:
                        70 +
                        (MediaQuery.textScalerOf(context).scale(12) - 12).clamp(
                          0,
                          34,
                        ),
                    selectedIndex: _tab,
                    onDestinationSelected: (index) {
                      if (index == _tab) return;
                      HapticFeedback.selectionClick();
                      _selectTab(index);
                    },
                    destinations: [
                      for (var index = 0; index < _titles.length; index++)
                        NavigationDestination(
                          icon: Icon(
                            icons[index],
                            color: index == _tab
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                          label: tr(context, titles[index]),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.onDisease});

  final ValueChanged<String> onDisease;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().currentUser;
    final reports = context.watch<ReportViewModel>();
    final colors = Theme.of(context).colorScheme;
    final diseaseCounts = reports.approvedByDisease.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return RefreshIndicator(
      onRefresh: () async {
        await reports.syncPending();
        await reports.loadAll();
      },
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.paddingOf(context).bottom + 16,
        ),
        children: [
          Text(
            tr(context, 'Welcome, {name}', {'name': user?.name ?? ''}),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          if (user?.role == UserRole.public) ...[
            const RedZoneBanner(),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              _StatCard(
                label: 'Verified cases',
                value: reports.approvedReports.length,
                color: colors.primary,
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Pending review',
                value: reports.pendingReports.length,
                color: colors.tertiary,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Tr(
            'Verified cases by disease',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if (diseaseCounts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Tr('No verified cases yet'),
            ),
          for (final entry in diseaseCounts)
            IosCard(
              onPressed: () => onDisease(entry.key),
              child: ListTile(
                title: Tr(entry.key),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: LinearProgressIndicator(
                    color: diseaseInk(context, entry.key),
                    value: entry.value / reports.approvedReports.length,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    backgroundColor: diseaseInk(
                      context,
                      entry.key,
                    ).withValues(alpha: .13),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${entry.value}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right,
                      color: colors.onSurfaceVariant,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReportTools extends StatelessWidget {
  const _ReportTools({required this.role});

  final UserRole? role;

  @override
  Widget build(BuildContext context) {
    final destinations = switch (role) {
      UserRole.public => [
        (Icons.add_circle_outline, 'Report symptoms', const ReportFormScreen()),
      ],
      UserRole.healthOfficer => [
        (
          Icons.fact_check_outlined,
          'Review reports',
          const ReviewReportsScreen(),
        ),
        (Icons.history, 'Audit Trail', const AuditLogScreen(reportsOnly: true)),
      ],
      UserRole.admin => [
        (
          Icons.manage_accounts_outlined,
          'Manage Users',
          const ManageUsersScreen(),
        ),
        (Icons.history, 'Audit Trail', const AuditLogScreen()),
      ],
      null => <(IconData, String, Widget)>[],
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          for (final (icon, title, screen) in destinations)
            IosCard(
              onPressed: () => Navigator.of(context).push(iosRoute(screen)),
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: role == UserRole.public ? 4 : 22,
                ),
                leading: HealthSymbol(icon),
                title: Tr(title),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: IosCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Icon(
              label == 'Verified cases'
                  ? Icons.verified_outlined
                  : Icons.schedule_rounded,
              color: color,
              size: 22,
            ),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
            Tr(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}
