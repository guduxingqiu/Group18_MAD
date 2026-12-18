import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/desktop_row.dart';
import '../models/audit_log.dart';
import '../models/disease_list.dart';
import '../viewmodel/report_viewmodel.dart';
import 'report_search.dart';
import '../models/report_code.dart';
import 'report_details.dart';
import '../models/outbreak_report.dart';

class AuditLogScreen extends StatelessWidget {
  const AuditLogScreen({
    super.key,
    this.reportsOnly = false,
    this.embedded = false,
  });
  final bool embedded;
  final bool reportsOnly;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportViewModel>();
    final list = AuditLogList(
      logs: vm.auditLogs,
      approved: vm.approvedReports,
      reportsOnly: reportsOnly,
      reports: reportsOnly ? vm.reports : const [],
    );
    if (embedded) return list;
    return Scaffold(
      appBar: AppBar(
        title: const Tr('Audit Trail'),
        actions: [
          IconButton(
            onPressed: vm.loadAll,
            tooltip: MaterialLocalizations.of(context)
                .refreshIndicatorSemanticLabel,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: list,
        ),
      ),
    );
  }
}

class AuditLogList extends StatelessWidget {
  const AuditLogList({
    super.key,
    required this.logs,
    this.reportsOnly = false,
    this.reports = const [],
    this.approved = const [],
  });
  final List<OutbreakReport> reports, approved;
  final List<AuditLog> logs;
  final bool reportsOnly;
  static const _actions = {
    'submitted': 'Submitted',
    'approved': 'Approved',
    'rejected': 'Rejected',
    'role_changed': 'Role changed',
  };

  String _actor(BuildContext context, AuditLog log) {
    if (log.action == 'submitted' && log.isAnonymous != false) {
      return tr(
        context,
        log.isAnonymous == true ? 'Anonymous user' : 'Name unavailable',
      );
    }
    final name = log.actorName?.trim();
    if (name != null && name.isNotEmpty && name != log.performedBy) return name;
    return tr(context, switch (log.action) {
      'role_changed' => 'Admin',
      'approved' || 'rejected' => 'Health officer',
      _ => 'Name unavailable',
    });
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final r in reports) r.id: r};
    final names = {for (final r in reports) r.id: r.code};
    final diseases = {
      for (final r in [...approved, ...reports]) r.id: r.disease,
    };
    for (final l in logs) {
      if (l.action == 'role_changed') continue;
      if (l.disease?.trim().isNotEmpty == true)
        diseases[l.reportId] = l.disease!.trim();
      final date =
          l.submittedAt ?? (l.action == 'submitted' ? l.timestamp : null);
      if (date != null &&
          l.disease != null &&
          l.isAnonymous != null &&
          l.hasImage != null) {
        names[l.reportId] = diseaseCode(
          l.disease!,
          l.isAnonymous!,
          l.hasImage!,
          date,
        );
      }
    }
    String label(AuditLog l) {
      if (l.action != 'role_changed') return names[l.reportId] ?? l.reportId;
      final legacy = RegExp(
        r'(public|healthOfficer|admin) -> (public|healthOfficer|admin)$',
      ).firstMatch(l.reason ?? '');
      final from = l.fromRole ?? legacy?.group(1),
          to = l.toRole ?? legacy?.group(2);
      return from == null || to == null
          ? tr(context, 'Role changed')
          : roleCode(from, to, l.timestamp);
    }

    final decisions = {
      for (final l in logs)
        if (l.action == 'approved' || l.action == 'rejected') l.reportId: l,
    };
    final source = logs.reversed.where(
      (l) => !reportsOnly || l.action != 'role_changed',
    );
    return ReportSearch(
      all: 'All actions',
      diseases: {...inScopeDiseases, ...diseases.values},
      hint: 'Search activity',
      options: _actions.values.where(
        (a) => !reportsOnly || a != 'Role changed',
      ),
      builder: (query, toolbar) {
        final results = source.where((l) {
          final action = _actions[l.action] ?? l.action;
          return query.accepts(diseases[l.reportId]) &&
              query.matches(action, l.timestamp, [
                label(l),
                l.targetName,
                action,
                tr(context, action),
                l.reportId,
                l.disease,
                if (l.disease != null) tr(context, l.disease!),
                l.reason,
                l.symptoms,
                _actor(context, l),
              ]);
        }).toList();
        return LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 720;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: toolbar,
                ),
                if (wide)
                  const DesktopRow(
                    header: true,
                    cells: [
                      (5, Tr('Activity')),
                      (2, Tr('By')),
                      (2, Tr('Date and time')),
                    ],
                  ),
                Expanded(
                  child: results.isEmpty
                      ? Center(
                          child: Tr(
                            source.isEmpty ? 'No activity yet' : 'No matches',
                          ),
                        )
                      : ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final l = results[i];
                            final decision = decisions[l.reportId];
                            final report = byId[l.reportId];
                            final open = l.action == 'role_changed'
                                ? () => _showRoleChange(
                                    context,
                                    l,
                                    label(l),
                                    _actor(context, l),
                                  )
                                : (decision != null || report != null)
                                ? () => showReportDetails(
                                    context,
                                    report: report,
                                    log: decision,
                                    showReporter: true,
                                  )
                                : null;
                            final action = switch (l.action) {
                              'role_changed' => 'Role changed for user {id}',
                              'submitted' => 'Report {id} submitted',
                              'approved' => 'Report {id} approved',
                              'rejected' => 'Report {id} rejected',
                              _ => 'Report {id} updated',
                            };
                            final title = l.action == 'role_changed'
                                ? label(l)
                                : tr(context, action, {'id': label(l)});
                            final actor = _actor(context, l);
                            final details = [
                              if (l.targetName != null) l.targetName!,
                              if (diseases[l.reportId] case final disease?)
                                tr(context, disease),
                              if (l.reason != null &&
                                  l.action != 'role_changed')
                                tr(context, 'Reason: {reason}', {
                                  'reason': l.reason!,
                                }),
                            ].join(' · ');
                            final loc = MaterialLocalizations.of(context);
                            final stamp = l.timestamp.toLocal();
                            final when =
                                '${loc.formatShortDate(stamp)} · ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(stamp))}';
                            final colors = Theme.of(context).colorScheme;
                            final icon = Icon(
                              switch (l.action) {
                                'approved' => Icons.check_circle_outline,
                                'rejected' => Icons.cancel_outlined,
                                'role_changed' =>
                                  Icons.manage_accounts_outlined,
                                _ => Icons.upload_file,
                              },
                              color: l.action == 'rejected'
                                  ? colors.error
                                  : colors.primary,
                            );
                            if (wide)
                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: open,
                                  child: DesktopRow(
                                    cells: [
                                      (
                                        5,
                                        Row(
                                          children: [
                                            icon,
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    title,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall,
                                                  ),
                                                  if (details.isNotEmpty)
                                                    Text(details),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      (2, Text(actor)),
                                      (
                                        2,
                                        Row(
                                          children: [
                                            Expanded(child: Text(when)),
                                            if (open != null)
                                              const Icon(Icons.chevron_right),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            return ListTile(
                              onTap: open,
                              trailing: open == null
                                  ? null
                                  : const Icon(Icons.chevron_right),
                              leading: icon,
                              title: Text(title),
                              subtitle: Text(
                                [
                                  tr(context, 'By {user}', {'user': actor}),
                                  when,
                                  if (details.isNotEmpty) details,
                                ].join('\n'),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

Future<void> _showRoleChange(
  BuildContext context,
  AuditLog log,
  String code,
  String actor,
) {
  final legacy = log.fromRole == null
      ? RegExp(
          r'^(.+): (public|healthOfficer|admin) -> (public|healthOfficer|admin)$',
        ).firstMatch(log.reason ?? '')
      : null;
  String role(String? value) => switch (value) {
    'public' => tr(context, 'Public'),
    'healthOfficer' => tr(context, 'Health officer'),
    'admin' => tr(context, 'Admin'),
    _ => '—',
  };
  final oldRole = role(log.fromRole ?? legacy?.group(2));
  final newRole = role(log.toRole ?? legacy?.group(3));
  final loc = MaterialLocalizations.of(context);
  final date = log.timestamp.toLocal();
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Tr('Role changed'),
      scrollable: true,
      content: SizedBox(
        width: 500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(code, style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 16),
            SelectableText(
              log.targetName ?? legacy?.group(1) ?? tr(ctx, 'Name unavailable'),
            ),
            Text('$oldRole → $newRole'),
            const Divider(height: 32),
            Text(tr(ctx, 'By {user}', {'user': actor})),
            Text(
              '${loc.formatShortDate(date)} · ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(date))}',
            ),
            const SizedBox(height: 16),
            SelectableText(
              tr(ctx, 'Reason: {reason}', {
                'reason': legacy == null ? log.reason ?? '—' : '—',
              }),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(loc.closeButtonLabel),
        ),
      ],
    ),
  );
}
