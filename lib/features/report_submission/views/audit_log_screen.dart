import '../../../core/constants/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/audit_log.dart';
import '../viewmodel/report_viewmodel.dart';

class AuditLogScreen extends StatelessWidget {
  const AuditLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Tr('Audit Trail')),
      body: AuditLogList(logs: context.watch<ReportViewModel>().auditLogs),
    );
  }
}

class AuditLogList extends StatelessWidget {
  const AuditLogList({super.key, required this.logs});

  final List<AuditLog> logs;

  @override
  Widget build(BuildContext context) {
    return logs.isEmpty
        ? const Center(child: Tr('No activity yet'))
        : ListView.separated(
            itemCount: logs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final l = logs[logs.length - 1 - i];
              final action = switch (l.action) {
                'role_changed' => 'Role changed for user {id}',
                'submitted' => 'Report {id} submitted',
                'approved' => 'Report {id} approved',
                'rejected' => 'Report {id} rejected',
                _ => 'Report {id} updated',
              };
              final localizations = MaterialLocalizations.of(context);
              final timestamp = l.timestamp.toLocal();
              final date = localizations.formatMediumDate(timestamp);
              final time = localizations.formatTimeOfDay(
                TimeOfDay.fromDateTime(timestamp),
              );
              return ListTile(
                leading: Icon(switch (l.action) {
                  'approved' => Icons.check_circle,
                  'rejected' => Icons.cancel,
                  'role_changed' => Icons.manage_accounts,
                  _ => Icons.upload_file,
                }),
                title: Text(tr(context, action, {'id': l.reportId})),
                subtitle: Text(
                  '${tr(context, 'By {user}', {'user': l.performedBy})} • $date $time'
                  '${l.reason != null ? '\n${tr(context, 'Reason: {reason}', {'reason': l.reason!})}' : ''}',
                ),
                isThreeLine: l.reason != null,
              );
            },
          );
  }
}
