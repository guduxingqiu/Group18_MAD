import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../report_submission/viewmodel/report_viewmodel.dart';
import '../../report_submission/models/outbreak_report.dart';
import '../viewmodel/proximity_viewmodel.dart';

class RedZoneBanner extends StatefulWidget {
  const RedZoneBanner({super.key});

  @override
  State<RedZoneBanner> createState() => _RedZoneBannerState();
}

class _RedZoneBannerState extends State<RedZoneBanner> {
  late final ProximityViewModel _vm;
  late final ReportViewModel _reports;
  List<OutbreakReport>? _lastCases;

  @override
  void initState() {
    super.initState();
    _vm = context.read<ProximityViewModel>();
    _reports = context.read<ReportViewModel>();
    _reports.addListener(_casesChanged);
    _casesChanged();
  }

  void _casesChanged() {
    // An empty list before the first Firestore result is not an all-clear.
    if (!_reports.hasLoadedCases) return;
    final cases = _reports.approvedReports;
    if (identical(cases, _lastCases)) return;
    _lastCases = cases;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_lastCases, cases)) {
        _vm.startMonitoring(() => cases);
      }
    });
  }

  @override
  void dispose() {
    _reports.removeListener(_casesChanged);
    _vm.stopMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProximityViewModel>();
    final colors = Theme.of(context).colorScheme;
    final (ready, caseError) = context.select<ReportViewModel, (bool, String?)>(
      (r) => (r.hasLoadedCases, r.caseError),
    );

    Color color;
    IconData icon;
    String title;
    String subtitle;

    if (caseError != null) {
      color = Colors.grey;
      icon = Icons.cloud_off_outlined;
      title = 'Red Zone check unavailable';
      subtitle = tr(context, caseError);
    } else if (!ready) {
      color = Colors.grey;
      icon = Icons.location_searching;
      title = 'Checking your area...';
      subtitle = tr(context, 'Loading reports…');
    } else if (vm.errorMessage != null) {
      color = Colors.grey;
      icon = Icons.location_off;
      title = 'Red Zone check unavailable';
      subtitle = tr(context, vm.errorMessage!);
    } else if (!vm.hasChecked) {
      color = Colors.grey;
      icon = Icons.location_searching;
      title = 'Checking your area...';
      subtitle = tr(context, 'Looking for verified outbreaks near you');
    } else if (vm.isInRedZone) {
      color = colors.brightness == Brightness.dark
          ? const Color(0xFFFF9791)
          : const Color(0xFFAD2025);
      icon = Icons.warning_amber_rounded;
      title = 'Red Zone: you are near an outbreak';
      subtitle = tr(
        context,
        '{count} verified case(s) within 1 km. Avoid stagnant water and crowded places.',
        {'count': vm.nearbyCaseCount},
      );
    } else {
      color = colors.brightness == Brightness.dark
          ? const Color(0xFF76DBA0)
          : const Color(0xFF14693D);
      icon = Icons.check_circle_outline;
      title = 'No verified outbreak within 1 km';
      subtitle = vm.nearestMeters == null
          ? tr(context, 'No verified cases reported yet')
          : tr(context, 'Nearest outbreak area is about {distance} km away', {
              'distance': (vm.nearestMeters! / 1000).toStringAsFixed(1),
            });
    }

    return Card(
      color: Color.alphaBlend(color.withValues(alpha: 0.08), colors.surface),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(context, title),
                    style: TextStyle(fontWeight: FontWeight.bold, color: color),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle),
                ],
              ),
            ),
            vm.isChecking || (!ready && caseError == null)
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : IconButton(
                    tooltip: tr(context, 'Check now'),
                    icon: const Icon(Icons.refresh),
                    onPressed: caseError == null ? vm.check : _reports.loadAll,
                  ),
          ],
        ),
      ),
    );
  }
}
