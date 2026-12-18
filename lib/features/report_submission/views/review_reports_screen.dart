import '../../../core/constants/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';
import 'report_search.dart';
import '../models/report_code.dart';
import '../models/outbreak_report.dart';
import '../viewmodel/report_viewmodel.dart';

class ReviewReportsScreen extends StatelessWidget {
  const ReviewReportsScreen({super.key, this.embedded = false});
  final bool embedded;

  Future<void> _review(
    BuildContext context,
    OutbreakReport report,
    bool approve,
  ) async {
    String reason = '';
    final form = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Tr(approve ? 'Approve report?' : 'Reject report?'),
        content: Form(
          key: form,
          child: TextFormField(
            onChanged: (v) => reason = v.trim(),
            validator: (v) => !approve && (v ?? '').trim().isEmpty
                ? tr(ctx, 'Reason (required)')
                : null,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: tr(
                ctx,
                approve ? 'Reason (optional)' : 'Reason (required)',
              ),
              border: const OutlineInputBorder(),
              helperText: tr(ctx, 'The reporter can see this reason.'),
              helperMaxLines: 2,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Tr('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(ctx, true);
            },
            child: Tr(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final officerId =
        context.read<AuthViewModel>().currentUser?.id ?? 'unknown';
    final vm = context.read<ReportViewModel>();
    await vm.reviewReport(
      reportId: report.id,
      officerId: officerId,
      approve: approve,
      reason: reason.isEmpty ? null : reason,
    );
    if (context.mounted && vm.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Tr(vm.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = context.watch<ReportViewModel>().pendingReports;

    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
              title: Text(
                '${tr(context, 'Pending Reports')} (${pending.length})',
              ),
            ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ReportSearch(
              all: 'All diseases',
              options: pending.map((r) => r.disease),
              builder: (query, toolbar) {
                final results = pending
                    .where(
                      (r) => query.matches(r.disease, r.createdAt, [
                        r.id,
                        r.code,
                        r.disease,
                        tr(context, r.disease),
                        r.symptoms,
                        r.locationName,
                        reporterLabel(context, r),
                      ]),
                    )
                    .toList();
                Widget card(OutbreakReport r) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.code),
                          Tr(
                            r.disease,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(r.symptoms),
                          const SizedBox(height: 8),
                          if (r.photoBytes != null) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => showDialog(
                                context: context,
                                builder: (_) => Dialog(
                                  child: InteractiveViewer(
                                    child: Image.memory(r.photoBytes!),
                                  ),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  r.photoBytes!,
                                  height: 160,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const Tr(
                              'Tap the photo to enlarge',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                          Text(
                            r.locationName ??
                                '${r.latitude.toStringAsFixed(4)}, ${r.longitude.toStringAsFixed(4)}',
                          ),
                          Text(
                            tr(context, 'Reported by: {user}', {
                              'user': reporterLabel(context, r),
                            }),
                          ),
                          Text(
                            tr(context, 'Time: {time}', {
                              'time': r.createdAt.toLocal(),
                            }),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => _review(context, r, false),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                ),
                                child: const Tr('Reject'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: () => _review(context, r, true),
                                child: const Tr('Approve'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, box) {
                    final columns = box.maxWidth >= 820 ? 2 : 1;
                    return ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: results.isEmpty
                          ? 2
                          : 1 + (results.length / columns).ceil(),
                      itemBuilder: (context, index) {
                        if (index == 0) return toolbar;
                        if (results.isEmpty)
                          return Center(
                            child: Tr(
                              pending.isEmpty
                                  ? 'No reports waiting for review'
                                  : 'No matches',
                            ),
                          );
                        final start = (index - 1) * columns;
                        if (columns == 1) return card(results[start]);
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: card(results[start])),
                            const SizedBox(width: 12),
                            Expanded(
                              child: start + 1 < results.length
                                  ? card(results[start + 1])
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
