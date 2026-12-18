import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/widgets/ios_widgets.dart';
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
import '../../report_submission/views/report_details.dart';

class DesktopWorkspace extends StatefulWidget {
  const DesktopWorkspace({super.key, required this.role});
  final UserRole role;
  @override
  State<DesktopWorkspace> createState() => _DesktopWorkspaceState();
}

class _DesktopWorkspaceState extends State<DesktopWorkspace> {
  bool compact = false, hover = false;
  int _tab = 0;
  String _disease = '';
  void _select(int tab, [String disease = '']) {
    if (_tab == tab && _disease == disease) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tab = tab;
      _disease = disease;
    });
    if (tab == 3 && widget.role != UserRole.public) {
      context.read<ReportViewModel>().loadAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = context.watch<AuthViewModel>().currentUser;
    if (user == null) return const SizedBox.shrink();
    final vm = context.watch<ReportViewModel>();
    final officer = widget.role == UserRole.healthOfficer;
    final member = widget.role == UserRole.public;
    final nav = [
      (Icons.dashboard_outlined, 'Dashboard'),
      (Icons.map_outlined, 'Outbreak map'),
      if (member)
        (Icons.assignment_outlined, 'My reports')
      else if (officer)
        (Icons.fact_check_outlined, 'Review reports')
      else
        (Icons.manage_accounts_outlined, 'Manage Users'),
      if (!member) (Icons.history, 'Audit Trail'),
      (Icons.person_outline, 'Profile'),
    ];
    final role = member
        ? 'Public'
        : officer
        ? 'Health officer'
        : 'Administrator';
    return Scaffold(
      body: SafeArea(
        child: AnimatedAmbientBackground(
          tint: _tab == 0
              ? AmbientTint.dashboard
              : _tab == 1
              ? AmbientTint.map
              : _tab == nav.length - 1
              ? AmbientTint.profile
              : AmbientTint.reports,
          child: Row(
            children: [
              SizedBox(
                width: compact ? 76 : 252,
                child: Material(
                  color: colors.surface.withValues(alpha: .69),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 96,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (!compact) ...[
                              const SizedBox(width: 12),
                              Icon(
                                Icons.health_and_safety,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'What The Health',
                                  style: TextStyle(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ],
                            MouseRegion(
                              onEnter: (_) => setState(() => hover = true),
                              onExit: (_) => setState(() => hover = false),
                              child: IconButton(
                                tooltip: tr(
                                  context,
                                  compact ? 'Show sidebar' : 'Hide sidebar',
                                ),
                                onPressed: () => setState(() {
                                  compact = !compact;
                                  hover = false;
                                }),
                                icon: Icon(
                                  compact
                                      ? (hover
                                            ? Icons.keyboard_double_arrow_right
                                            : Icons.health_and_safety)
                                      : Icons.keyboard_double_arrow_left,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            for (final (i, item)
                                in nav.take(nav.length - 1).indexed)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Material(
                                  borderRadius: BorderRadius.circular(12),
                                  color: _tab == i
                                      ? colors.primaryContainer
                                      : Colors.transparent,
                                  child: compact
                                      ? IconButton(
                                          tooltip: tr(context, item.$2),
                                          onPressed: () => _select(i),
                                          icon: Icon(
                                            item.$1,
                                            color: colors.onSurface,
                                          ),
                                        )
                                      : ListTile(
                                          selected: _tab == i,
                                          selectedColor:
                                              colors.onPrimaryContainer,
                                          leading: Icon(
                                            item.$1,
                                            color: colors.onSurface,
                                          ),
                                          title: Tr(
                                            item.$2,
                                            style: TextStyle(
                                              fontWeight: _tab == i
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              color: _tab == i
                                                  ? colors.onPrimaryContainer
                                                  : colors.onSurface,
                                            ),
                                          ),
                                          onTap: () => _select(i),
                                        ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Divider(
                        color: colors.outlineVariant,
                        indent: 16,
                        endIndent: 16,
                      ),
                      if (compact)
                        IconButton(
                          tooltip: tr(context, 'Profile'),
                          onPressed: () => _select(nav.length - 1),
                          icon: Icon(
                            Icons.person_outline,
                            color: colors.onSurface,
                          ),
                        )
                      else
                        ListTile(
                          onTap: () => _select(nav.length - 1),
                          leading: const CircleAvatar(
                            child: Icon(Icons.person_outline),
                          ),
                          title: Text(
                            user.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colors.onSurface),
                          ),
                          subtitle: Tr(
                            role,
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: .62),
                        border: Border(
                          bottom: BorderSide(
                            color: colors.outlineVariant.withValues(alpha: .4),
                            width: .5,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 18,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Tr(
                              nav[_tab].$2,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (_tab != nav.length - 1 &&
                              !(widget.role == UserRole.admin && _tab == 2))
                            IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .refreshIndicatorSemanticLabel,
                              onPressed: () async {
                                await vm.syncPending();
                                await vm.loadAll();
                              },
                              icon: const Icon(Icons.refresh),
                            ),
                          const SizedBox(width: 14),
                          if (member)
                            FilledButton.icon(
                              onPressed: () =>
                                  Navigator.of(context)
                                      .push(iosRoute(const ReportFormScreen())),
                              icon: const Icon(Icons.add),
                              label: const Tr('Report symptoms'),
                            )
                          else if (_tab == 0)
                            FilledButton.icon(
                              onPressed: () => _select(2),
                              icon: Icon(nav[2].$1),
                              label: Tr(nav[2].$2),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Offstage(
                              offstage: _tab != 0,
                              child: ExcludeFocus(
                                excluding: _tab != 0,
                                child: _Dashboard(
                                  select: _select,
                                  role: widget.role,
                                ),
                              ),
                            ),
                            if (_tab == 1)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: OutbreakMapScreen(
                                  key: ValueKey(_disease),
                                  embedded: true,
                                  initialDisease: _disease,
                                ),
                              ),
                            if (_tab == 2)
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: member
                                    ? const ReportHistoryScreen(embedded: true)
                                    : officer
                                    ? const ReviewReportsScreen(embedded: true)
                                    : const ManageUsersScreen(embedded: true),
                              ),
                            if (!member && _tab == 3)
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: AuditLogScreen(
                                  embedded: true,
                                  reportsOnly: officer,
                                ),
                              ),
                            if (_tab == nav.length - 1)
                              const ProfileScreen(embedded: true),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.select, required this.role});
  final void Function(int, [String]) select;
  final UserRole role;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final vm = context.watch<ReportViewModel>();
    final member = role == UserRole.public;
    final admin = role == UserRole.admin;
    final counts = vm.approvedByDisease.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = vm.approvedReports.length;
    final recent = vm.ownReports.take(6);
    final logs = vm.auditLogs.reversed
        .where((l) => admin || l.action != 'role_changed')
        .take(6);
    final loc = MaterialLocalizations.of(context);
    Widget metric(
      String name,
      int value,
      IconData icon,
      int tab,
      Color color,
    ) => Expanded(
      child: Card(
        child: InkWell(
          onTap: () => select(tab),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  foregroundColor: color,
                  child: Icon(icon),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$value',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Tr(name),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Widget panel(String title, List<Widget> rows) => Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Tr(title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 18),
            ...rows,
          ],
        ),
      ),
    );
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Text(
            tr(context, 'Welcome, {name}', {
              'name': context.watch<AuthViewModel>().currentUser?.name ?? '',
            }),
            style: theme.textTheme.headlineSmall,
          ),
        ),
        if (member) ...[const RedZoneBanner(), const SizedBox(height: 12)],
        Row(
          children: [
            metric(
              'Verified cases',
              total,
              Icons.verified_outlined,
              1,
              colors.primary,
            ),
            const SizedBox(width: 12),
            metric(
              'Diseases',
              counts.length,
              Icons.biotech_outlined,
              1,
              colors.tertiary,
            ),
            const SizedBox(width: 12),
            if (admin)
              metric(
                'Audit Trail',
                vm.auditLogs.length,
                Icons.history,
                3,
                colors.primary,
              )
            else
              metric(
                'Pending review',
                vm.pendingReports.length,
                Icons.schedule,
                2,
                colors.primary,
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (admin) ...[_ActivityChart(vm), const SizedBox(height: 16)],
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 6,
                child: panel('Verified cases by disease', [
                  if (counts.isEmpty) const Tr('No verified cases yet'),
                  for (final entry in counts)
                    InkWell(
                      onTap: () => select(1, entry.key),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: Tr(entry.key)),
                                Text(
                                  '${entry.value}',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const Icon(Icons.chevron_right, size: 18),
                              ],
                            ),
                            const SizedBox(height: 9),
                            LinearProgressIndicator(
                              color: diseaseInk(context, entry.key),
                              backgroundColor: diseaseInk(
                                context,
                                entry.key,
                              ).withValues(alpha: .13),
                              value: entry.value / total,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => select(1),
                    icon: const Icon(Icons.map_outlined),
                    label: const Tr('Outbreak map'),
                  ),
                ]),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 5,
                child: panel('Recent activity', [
                  if (member) ...[
                    if (recent.isEmpty) const Tr('No submitted reports yet.'),
                    for (final r in recent)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Tr(r.disease),
                        subtitle: Tr(reportStatusLabel(r.status)),
                        trailing: Text(
                          loc.formatMediumDate(r.createdAt.toLocal()),
                        ),
                        onTap: () => showReportDetails(context, report: r),
                      ),
                  ] else ...[
                    if (logs.isEmpty) const Tr('No activity yet'),
                    for (final l in logs)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(switch (l.action) {
                          'approved' => Icons.check_circle_outline,
                          'rejected' => Icons.cancel_outlined,
                          'role_changed' => Icons.manage_accounts_outlined,
                          _ => Icons.upload_file,
                        }, color: colors.primary),
                        title: Tr(switch (l.action) {
                          'approved' => 'Approved',
                          'rejected' => 'Rejected',
                          'role_changed' => 'Role changed',
                          _ => 'Submitted',
                        }),
                        subtitle: l.disease == null ? null : Tr(l.disease!),
                        trailing: Text(
                          loc.formatMediumDate(l.timestamp.toLocal()),
                        ),
                        onTap: () => select(3),
                      ),
                  ],
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => select(member ? 2 : 3),
                    child: Tr(member ? 'My reports' : 'Audit Trail'),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActivityChart extends StatelessWidget {
  const _ActivityChart(this.vm);
  final ReportViewModel vm;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = [
      for (int i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final counts = List.filled(7, 0);
    for (final log in vm.auditLogs) {
      if (log.action != 'submitted') continue;
      final i = days.indexOf(DateUtils.dateOnly(log.timestamp.toLocal()));
      if (i >= 0) counts[i]++;
    }
    final peak = counts.fold<int>(1, (a, b) => a > b ? a : b);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${tr(context, 'Submitted')} · ${tr(context, 'Last 7 days')}',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, date) in days.indexed)
                  Expanded(
                    child: Column(
                      children: [
                        Text('${counts[i]}'),
                        const SizedBox(height: 5),
                        Container(
                          height: 2 + 76 * counts[i] / peak,
                          width: 44,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          MaterialLocalizations.of(context)
                              .formatShortMonthDay(date),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
