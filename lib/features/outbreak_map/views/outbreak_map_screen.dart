import '../../../core/widgets/ios_widgets.dart';
import '../../../core/constants/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/models/user_model.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';
import '../../report_submission/models/disease_list.dart';
import '../../report_submission/models/outbreak_report.dart';
import '../../report_submission/viewmodel/report_viewmodel.dart';

class OutbreakMapScreen extends StatefulWidget {
  const OutbreakMapScreen({
    super.key,
    this.embedded = false,
    this.initialDisease = '',
  });

  final bool embedded;
  final String initialDisease;

  @override
  State<OutbreakMapScreen> createState() => _OutbreakMapScreenState();
}

class _OutbreakMapScreenState extends State<OutbreakMapScreen> {
  final _mapController = MapController();
  late String _disease = widget.initialDisease;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _selectDisease(
    String? value,
    List<OutbreakReport> reports,
    bool isOfficer,
  ) {
    final disease = value ?? '';
    setState(() => _disease = disease);
    final points = [
      for (final report in reports)
        if (disease.isEmpty || report.disease == disease)
          isOfficer
              ? LatLng(report.latitude, report.longitude)
              : _areaCenter(report),
    ];
    if (points.isEmpty) return;
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.all(36),
        maxZoom: 14,
      ),
    );
  }

  // Fallback centre when there are no verified cases yet. Change it to your campus.
  static const _defaultCenter = LatLng(2.29, 111.83);

  // Snap a report to the centre of a ~1 km grid cell (0.01 degrees).
  static LatLng _areaCenter(OutbreakReport r) => LatLng(
    (r.latitude * 100).floor() / 100 + 0.005,
    (r.longitude * 100).floor() / 100 + 0.005,
  );

  static Map<String, List<OutbreakReport>> _groupByArea(
    List<OutbreakReport> cases,
  ) {
    final map = <String, List<OutbreakReport>>{};
    for (final r in cases) {
      final key =
          '${(r.latitude * 100).floor()}_${(r.longitude * 100).floor()}';
      map.putIfAbsent(key, () => []).add(r);
    }
    return map;
  }

  void _showAreaDetails(BuildContext context, List<OutbreakReport> reports) {
    final counts = <String, int>{};
    for (final r in reports) {
      counts[r.disease] = (counts[r.disease] ?? 0) + 1;
    }
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(context, '{count} verified case(s) in this area', {
                'count': reports.length,
              }),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final e in counts.entries)
              Text('${tr(context, e.key)}: ${e.value}'),
            const SizedBox(height: 8),
            const Tr(
              'Exact locations are hidden to protect privacy.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  void _showExactDetails(BuildContext context, OutbreakReport r) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(context, r.disease),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              r.locationName ??
                  '${r.latitude.toStringAsFixed(5)}, ${r.longitude.toStringAsFixed(5)}',
            ),
            Text(tr(context, 'Reported by: {user}', {'user': r.userId})),
            Text(tr(context, 'Time: {time}', {'time': r.createdAt.toLocal()})),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthViewModel>().currentUser?.role;
    final isOfficer =
        role == UserRole.healthOfficer; // only officers see exact points
    final approved = context.watch<ReportViewModel>().approvedReports;
    final diseases = {
      ...inScopeDiseases,
      for (final report in approved)
        if (report.disease.isNotEmpty) report.disease,
      if (_disease.isNotEmpty) _disease,
    }.toList()..sort();
    final cases = _disease.isEmpty
        ? approved
        : approved.where((report) => report.disease == _disease).toList();
    final areas = _groupByArea(cases);

    final initialCase = cases.isNotEmpty
        ? cases.first
        : (approved.isEmpty ? null : approved.first);
    final center = initialCase == null
        ? _defaultCenter
        : isOfficer
        ? LatLng(initialCase.latitude, initialCase.longitude)
        : _areaCenter(initialCase);

    return Scaffold(
      backgroundColor: widget.embedded ? Colors.transparent : null,
      appBar: widget.embedded ? null : AppBar(title: const Tr('Outbreak map')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: IosCard(
              child: IosPicker<String>(
                icon: Icons.filter_list,
                title: tr(context, 'Disease'),
                value: _disease,
                options: {
                  '': tr(context, 'All diseases'),
                  for (final disease in diseases) disease: tr(context, disease),
                },
                onSelected: (value) =>
                    _selectDisease(value, approved, isOfficer),
              ),
            ),
          ),
          if (cases.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Tr('No verified cases to show.'),
            ),
          if (cases.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                tr(context, '{count} verified', {'count': cases.length}),
              ),
            ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(initialCenter: center, initialZoom: 14),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  // Replace with your applicationId from android/app/build.gradle.kts
                  userAgentPackageName: 'my.uts.wth.what_the_health',
                ),
                CircleLayer(
                  circles: isOfficer
                      ? [
                          for (final r in cases)
                            CircleMarker(
                              point: LatLng(r.latitude, r.longitude),
                              radius: 1000,
                              useRadiusInMeter: true,
                              color: AppColors.danger.withValues(alpha: 0.15),
                              borderColor: AppColors.danger,
                              borderStrokeWidth: 2,
                            ),
                        ]
                      : [
                          for (final group in areas.values)
                            CircleMarker(
                              point: _areaCenter(group.first),
                              radius: 1000,
                              useRadiusInMeter: true,
                              color: AppColors.danger.withValues(alpha: 0.2),
                              borderColor: AppColors.danger,
                              borderStrokeWidth: 2,
                            ),
                        ],
                ),
                MarkerLayer(
                  markers: isOfficer
                      ? [
                          for (final r in cases)
                            Marker(
                              point: LatLng(r.latitude, r.longitude),
                              width: 44,
                              height: 44,
                              child: GestureDetector(
                                onTap: () => _showExactDetails(context, r),
                                child: const Icon(
                                  Icons.location_on,
                                  color: AppColors.danger,
                                  size: 44,
                                ),
                              ),
                            ),
                        ]
                      : [
                          for (final group in areas.values)
                            Marker(
                              point: _areaCenter(group.first),
                              width: 40,
                              height: 40,
                              child: GestureDetector(
                                onTap: () => _showAreaDetails(context, group),
                                child: CircleAvatar(
                                  backgroundColor: AppColors.danger,
                                  child: Text(
                                    '${group.length}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
