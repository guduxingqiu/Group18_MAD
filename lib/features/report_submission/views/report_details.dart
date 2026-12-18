import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../models/audit_log.dart';
import '../models/outbreak_report.dart';
import 'report_search.dart';
import '../models/report_code.dart';

String reportStatusLabel(ReportStatus status) => switch (status) {
  ReportStatus.pending => 'Pending review',
  ReportStatus.approved => 'Approved',
  ReportStatus.rejected => 'Rejected',
};

class ReportDetails extends StatelessWidget {
  const ReportDetails({
    super.key,
    this.report,
    this.log,
    this.showReporter = false,
  }) : assert(report != null || log != null);
  final OutbreakReport? report;
  final AuditLog? log;
  final bool showReporter;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final log = this.log;
    final loc = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final reviewed = r?.reviewedAt ?? log?.timestamp;
    final reason = r?.reviewReason ?? log?.reason;
    final symptoms = r?.symptoms ?? log?.symptoms;
    final submitted = r?.createdAt ?? log?.submittedAt;
    String stamp(DateTime date) {
      final d = date.toLocal();
      return '${loc.formatShortDate(d)} · ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(d))}';
    }

    Widget field(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tr(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(value),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        field(
          'Report',
          r?.code ??
              (log!.submittedAt != null &&
                      log.hasImage != null &&
                      log.isAnonymous != null &&
                      log.disease != null
                  ? diseaseCode(
                      log.disease!,
                      log.isAnonymous!,
                      log.hasImage!,
                      log.submittedAt!,
                    )
                  : log.reportId),
        ),
        if (r != null || log?.disease != null)
          field('Disease', tr(context, r?.disease ?? log!.disease!)),
        if (submitted != null) field('Submitted', stamp(submitted)),
        if (showReporter && r != null)
          Text(
            tr(context, 'Reported by: {user}', {
              'user': reporterLabel(context, r),
            }),
          ),
        if (symptoms != null)
          field('Symptoms', symptoms)
        else
          const Tr('Review details are unavailable for this earlier report.'),
        if (r != null)
          field(
            'Location',
            r.locationName ??
                '${r.latitude.toStringAsFixed(5)}, ${r.longitude.toStringAsFixed(5)}',
          ),
        if (r?.photoBytes case final bytes?)
          Image.memory(bytes, height: 220, fit: BoxFit.contain),
        const Divider(),
        field(
          'Status',
          tr(
            context,
            r == null
                ? (log!.action == 'approved' ? 'Approved' : 'Rejected')
                : reportStatusLabel(r.status),
          ),
        ),
        if (reviewed != null) field('Reviewed', stamp(reviewed)),
        if (reason != null && reason.isNotEmpty)
          Text(tr(context, 'Reason: {reason}', {'reason': reason})),
      ],
    );
  }
}

Future<void> showReportDetails(
  BuildContext context, {
  OutbreakReport? report,
  AuditLog? log,
  bool showReporter = false,
}) => showDialog<void>(
  context: context,
  builder: (ctx) => AlertDialog(
    title: const Tr('Report details'),
    content: SizedBox(
      width: 540,
      child: SingleChildScrollView(
        child: ReportDetails(
          report: report,
          log: log,
          showReporter: showReporter,
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
      ),
    ],
  ),
);
