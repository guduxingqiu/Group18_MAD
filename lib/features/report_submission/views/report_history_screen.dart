import '../../../core/widgets/ios_widgets.dart';
import '../../../core/constants/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'report_search.dart';
import '../models/report_code.dart';
import 'report_details.dart';
import '../../../core/widgets/desktop_row.dart';
import '../models/outbreak_report.dart';
import '../viewmodel/report_viewmodel.dart';

class ReportHistoryScreen extends StatelessWidget {
  const ReportHistoryScreen({super.key, this.embedded = false, this.tools});

  final bool embedded;
  final Widget? tools;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportViewModel>();

    final desktop = tools == null && MediaQuery.sizeOf(context).width >= 1024;
    final dateFormat = MaterialLocalizations.of(context);

    return Scaffold(
      backgroundColor: embedded ? Colors.transparent : null,
      appBar: embedded ? null : AppBar(title: const Tr('My reports')),
      body: ReportSearch(
        all: 'All statuses',
        diseases: {
          for (final r in vm.ownReports) r.disease,
          for (final r in vm.unsentReports) r.disease,
        },
        options: [
          if (vm.unsentReports.isNotEmpty) 'Queued',
          'Pending review',
          'Approved',
          'Rejected',
        ],
        builder: (query, toolbar) {
          final unsent = vm.unsentReports.reversed.where(
            (r) =>
                query.accepts(r.disease) &&
                query.matches('Queued', r.queuedAt, [
                  r.id,
                  r.disease,
                  tr(context, r.disease),
                  r.symptoms,
                  r.locationName,
                  tr(context, 'Queued'),
                ]),
          );
          final reports = vm.ownReports.where((r) {
            final status = switch (r.status) {
              ReportStatus.pending => 'Pending review',
              ReportStatus.approved => 'Approved',
              ReportStatus.rejected => 'Rejected',
            };
            return query.accepts(r.disease) &&
                query.matches(status, r.createdAt, [
                  r.code,
                  r.id,
                  r.disease,
                  tr(context, r.disease),
                  r.symptoms,
                  r.locationName,
                  tr(context, status),
                  r.reviewReason,
                ]);
          });
          return RefreshIndicator(
            onRefresh: () async {
              await vm.syncPending();
              await vm.loadAll();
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
                if (tools != null && !desktop) tools!,
                toolbar,
                if (unsent.isNotEmpty) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Tr('Waiting to send'),
                    subtitle: Tr(vm.syncError ?? 'Saved on this device.'),
                    trailing: IosTextButton(
                      onPressed: vm.isSyncing ? null : vm.syncPending,
                      child: Tr(vm.isSyncing ? 'Sending…' : 'Send now'),
                    ),
                  ),
                  for (final report in unsent)
                    IosExpandableCard(
                      key: ValueKey(report.id),
                      leading: const Icon(Icons.cloud_off_outlined),
                      title: Tr(report.disease),
                      subtitle: Text(
                        report.queuedAt == null
                            ? tr(context, 'Queued')
                            : tr(context, 'Queued {date}', {
                                'date': dateFormat.formatMediumDate(
                                  report.queuedAt!.toLocal(),
                                ),
                              }),
                      ),
                      children: [ListTile(title: Text(report.symptoms))],
                    ),
                  const SizedBox(height: 16),
                ],
                if (vm.historyError != null) Tr(vm.historyError!),
                if (reports.isEmpty &&
                    unsent.isEmpty &&
                    (vm.ownReports.isNotEmpty || vm.unsentReports.isNotEmpty))
                  const Center(child: Tr('No matches'))
                else if (reports.isEmpty &&
                    unsent.isEmpty &&
                    vm.historyError == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Tr(
                      vm.hasLoadedHistory
                          ? 'No submitted reports yet.'
                          : vm.errorMessage ?? 'Loading reports…',
                    ),
                  ),
                if (desktop && reports.isNotEmpty)
                  const DesktopRow(
                    header: true,
                    cells: [
                      (3, Tr('Disease')),
                      (4, Tr('Location')),
                      (2, Tr('Submitted')),
                      (2, Tr('Status')),
                      (1, SizedBox.shrink()),
                    ],
                  ),
                for (final report in reports)
                  if (desktop)
                    Material(
                      color: Theme.of(context).colorScheme.surface,
                      child: InkWell(
                        onTap: () => showReportDetails(context, report: report),
                        child: DesktopRow(
                          cells: [
                            (
                              3,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Tr(report.disease),
                                  Text(report.code),
                                ],
                              ),
                            ),
                            (
                              4,
                              Text(
                                report.locationName ?? report.symptoms,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            (
                              2,
                              Text(
                                dateFormat.formatShortDate(
                                  report.createdAt.toLocal(),
                                ),
                              ),
                            ),
                            (2, Tr(reportStatusLabel(report.status))),
                            (1, const Icon(Icons.chevron_right)),
                          ],
                        ),
                      ),
                    )
                  else
                    IosExpandableCard(
                      key: ValueKey(report.id),
                      leading: HealthSymbol(
                        switch (report.status) {
                          ReportStatus.pending => Icons.schedule,
                          ReportStatus.approved => Icons.check_circle_outline,
                          ReportStatus.rejected => Icons.cancel_outlined,
                        },
                        color: switch (report.status) {
                          ReportStatus.pending => Theme.of(
                            context,
                          ).colorScheme.primary,
                          ReportStatus.approved => Theme.of(
                            context,
                          ).colorScheme.tertiary,
                          ReportStatus.rejected => Theme.of(
                            context,
                          ).colorScheme.error,
                        },
                      ),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Tr(
                            report.disease,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            report.code,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${tr(context, switch (report.status) {
                          ReportStatus.pending => 'Pending review',
                          ReportStatus.approved => 'Approved',
                          ReportStatus.rejected => 'Rejected',
                        })} · ${dateFormat.formatMediumDate(report.createdAt.toLocal())}',
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: ReportDetails(report: report),
                        ),
                      ],
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
