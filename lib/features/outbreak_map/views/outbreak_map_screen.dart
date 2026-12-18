import '../../../core/widgets/ios_widgets.dart';
import '../../../core/constants/app_strings.dart';

import '../../report_submission/views/report_search.dart';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/area_utils.dart';
import '../../notifications/viewmodel/proximity_viewmodel.dart';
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
  bool _waitingForCases = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _focusCases(List<OutbreakReport> reports, bool isOfficer) {
    final points = {
      for (final report in reports)
        if (_disease.isEmpty || report.disease == _disease)
          isOfficer
              ? LatLng(report.latitude, report.longitude)
              : _areaCenter(report),
    }.toList();
    if (points.isEmpty) return;
    if (points.length == 1) {
      _mapController.move(points.first, 14);
      return;
    }
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.all(36),
        maxZoom: 14,
      ),
    );
  }

  // Fallback centre when there are no verified cases yet.
  static const _defaultCenter = LatLng(2.29, 111.83);

  // Snap a report to the centre of a ~1 km grid cell (0.01 degrees).
  static LatLng _areaCenter(OutbreakReport r) =>
      areaCenter(r.latitude, r.longitude);

  static Map<String, List<OutbreakReport>> _groupByArea(
    List<OutbreakReport> cases,
  ) {
    final map = <String, List<OutbreakReport>>{};
    for (final r in cases) {
      final key = areaKey(r.latitude, r.longitude);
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
            Text(
              tr(context, 'Reported by: {user}', {
                'user': reporterLabel(context, r),
              }),
            ),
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
    final (reports, loaded, caseError) = context
        .select<ReportViewModel, (List<OutbreakReport>, bool, String?)>(
          (vm) => (vm.approvedReports, vm.hasLoadedCases, vm.caseError),
        );
    final emptyMessage =
        caseError ??
        (loaded ? 'No verified cases to show.' : 'Loading reports…');
    final approved = reports
        .where((r) => r.latitude.abs() <= 85.0511 && r.longitude.abs() <= 180)
        .toList();
    final diseases = {
      ...inScopeDiseases,
      for (final report in approved)
        if (report.disease.isNotEmpty) report.disease,
      if (_disease.isNotEmpty) _disease,
    }.toList()..sort();
    final cases = _disease.isEmpty
        ? approved
        : approved.where((report) => report.disease == _disease).toList();
    final areas = isOfficer
        ? const <String, List<OutbreakReport>>{}
        : _groupByArea(cases);
    final centers = isOfficer
        ? {for (final r in cases) LatLng(r.latitude, r.longitude)}
        : {for (final group in areas.values) _areaCenter(group.first)};
    // Exact pins can overlap far more than the grid cells on the public map.
    // Composite those rings together so streets and pins stay readable.
    final limitOverlap = isOfficer && centers.length > 4;
    void selectDisease(String? value) {
      setState(() {
        _waitingForCases = false;
        _disease = value ?? '';
      });
      _focusCases(approved, isOfficer);
    }

    // FlutterMap only applies initialCenter at mount. Reports may arrive later.
    if (_waitingForCases && cases.isNotEmpty) {
      _waitingForCases = false;
      final first = centers.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mapController.move(first, 14);
      });
    } else if (cases.isEmpty) {
      _waitingForCases = true;
    }

    final center = centers.firstOrNull ?? _defaultCenter;

    final controls = Column(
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
              onSelected: selectDisease,
            ),
          ),
        ),
        if (cases.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Tr(emptyMessage),
          ),
        if (cases.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              tr(context, '{count} verified', {'count': cases.length}),
            ),
          ),
      ],
    );
    final map = RepaintBoundary(
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: center,
          initialZoom: 14,
          minZoom: 3,
          maxZoom: 18,
          interactionOptions: const InteractionOptions(
            flags:
                InteractiveFlag.all &
                ~InteractiveFlag.rotate &
                ~(kIsWeb ? InteractiveFlag.flingAnimation : 0),
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            maxNativeZoom: 18,
            tileDisplay: const TileDisplay.instantaneous(),
            panBuffer: 1,
            keepBuffer: 1,
            userAgentPackageName: 'my.uts.wth.what_the_health',
          ),
          // These rings are visual only. Leave gestures to the markers and map.
          IgnorePointer(
            child: Opacity(
              opacity: limitOverlap ? 0.4 : 1,
              child: kIsWeb
                  ? _WebZones(centers, limitOverlap)
                  : CircleLayer(
                      circles: [
                        for (final point in centers)
                          CircleMarker(
                            point: point,
                            radius: ProximityViewModel.redZoneMeters,
                            useRadiusInMeter: true,
                            color: AppColors.danger.withValues(
                              alpha: limitOverlap ? 0.32 : 0.2,
                            ),
                            borderColor: AppColors.danger,
                            borderStrokeWidth: 2,
                          ),
                      ],
                    ),
            ),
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
    );
    return Scaffold(
      backgroundColor: widget.embedded ? Colors.transparent : null,
      appBar: widget.embedded ? null : AppBar(title: const Tr('Outbreak map')),
      body: LayoutBuilder(
        builder: (context, box) {
          final colors = Theme.of(context).colorScheme;
          final canvas = Stack(
            fit: StackFit.expand,
            children: [
              map,
              Positioned(
                right: 12,
                top: 12,
                child: Material(
                  elevation: 3,
                  color: colors.surface.withValues(alpha: .95),
                  shadowColor: Colors.black38,
                  borderRadius: BorderRadius.circular(22),
                  child: Column(
                    children: [
                      for (final delta in [1, -1])
                        IconButton(
                          icon: Icon(delta == 1 ? Icons.add : Icons.remove),
                          tooltip: delta == 1
                              ? tr(context, 'Zoom in')
                              : tr(context, 'Zoom out'),
                          onPressed: () {
                            final camera = _mapController.camera;
                            _mapController.move(
                              camera.center,
                              (camera.zoom + delta).clamp(3, 18).toDouble(),
                            );
                          },
                        ),
                      if (cases.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.center_focus_strong),
                          tooltip: tr(context, 'Fit cases'),
                          onPressed: () => _focusCases(cases, isOfficer),
                        ),
                    ],
                  ),
                ),
              ),
              if (cases.isNotEmpty)
                Positioned(
                  left: 12,
                  bottom: 20,
                  child: IgnorePointer(
                    child: Material(
                      elevation: 2,
                      color: colors.surface.withValues(alpha: .95),
                      borderRadius: BorderRadius.circular(18),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle_outlined,
                              size: 16,
                              color: AppColors.danger,
                            ),
                            SizedBox(width: 6),
                            Tr('1 km radius'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const Positioned(
                bottom: 0,
                right: 0,
                child: ColoredBox(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(3),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 11, color: Colors.black87),
                    ),
                  ),
                ),
              ),
            ],
          );
          if (box.maxWidth < 740)
            return Column(
              children: [
                controls,
                Expanded(child: canvas),
              ],
            );
          final counts = <String, int>{};
          for (final r in approved) {
            counts.update(r.disease, (n) => n + 1, ifAbsent: () => 1);
          }
          return Row(
            children: [
              SizedBox(
                width: 260,
                child: Material(
                  color: colors.surface,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Tr(
                          'Disease',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      for (final d in ['', ...diseases])
                        ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          selected: _disease == d,
                          selectedTileColor: colors.primaryContainer,
                          title: Tr(d.isEmpty ? 'All diseases' : d),
                          trailing: Text(
                            '${d.isEmpty ? approved.length : counts[d] ?? 0}',
                          ),
                          onTap: () => selectDisease(d),
                        ),
                      const Divider(),
                      if (cases.isEmpty) Tr(emptyMessage),
                      if (!isOfficer)
                        const Tr(
                          'Exact locations are hidden to protect privacy.',
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(child: canvas),
            ],
          );
        },
      ),
    );
  }
}

// Use the same projection and widget rendering path as the visible case pins.
class _WebZones extends StatelessWidget {
  const _WebZones(this.centers, this.limitOverlap);
  final Set<LatLng> centers;
  final bool limitOverlap;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    Marker zone(LatLng point) {
      final north = const Distance().offset(
        point,
        ProximityViewModel.redZoneMeters,
        0,
      );
      final diameter =
          2 *
          (camera.projectAtZoom(north) - camera.projectAtZoom(point)).distance;
      return Marker(
        point: point,
        width: diameter,
        height: diameter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.danger.withValues(
              alpha: limitOverlap ? 0.32 : 0.2,
            ),
            border: Border.all(color: AppColors.danger, width: 2),
          ),
        ),
      );
    }

    return MarkerLayer(markers: centers.map(zone).toList());
  }
}
