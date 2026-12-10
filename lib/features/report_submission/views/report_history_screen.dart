import '../../../core/widgets/ios_widgets.dart';
import '../../../core/constants/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/outbreak_report.dart';
import '../viewmodel/report_viewmodel.dart';

class ReportHistoryScreen extends StatelessWidget {
  const ReportHistoryScreen({super.key, this.embedded = false, this.tools});

  final bool embedded;
  final Widget? tools;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportViewModel>();
    final unsent = vm.unsentReports.reversed;
    final reports = vm.ownReports;
    final dateFormat = MaterialLocalizations.of(context);

    return Scaffold(
      backgroundColor: embedded ? Colors.transparent : null,
      appBar: embedded ? null : AppBar(title: const Tr('My reports')),
      body: RefreshIndicator(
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
            if (tools != null) tools!,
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
            if (reports.isEmpty && vm.historyError == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Tr(
                  vm.hasLoadedHistory
                      ? 'No submitted reports yet.'
                      : vm.errorMessage ?? 'Loading reports…',
                ),
              ),
            for (final report in reports)
              IosExpandableCard(
                key: ValueKey(report.id),
                leading: Icon(switch (report.status) {
                  ReportStatus.pending => Icons.schedule,
                  ReportStatus.approved => Icons.check_circle_outline,
                  ReportStatus.rejected => Icons.cancel_outlined,
                }),
                title: Tr(report.disease),
                subtitle: Text(
                  '${tr(context, switch (report.status) {
                    ReportStatus.pending => 'Pending review',
                    ReportStatus.approved => 'Approved',
                    ReportStatus.rejected => 'Rejected',
                  })} · ${dateFormat.formatMediumDate(report.createdAt.toLocal())}',
                ),
                children: [
                  ListTile(
                    title: Text(report.symptoms),
                    subtitle: report.locationName == null
                        ? null
                        : Text(report.locationName!),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
