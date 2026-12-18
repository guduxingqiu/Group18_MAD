import 'dart:typed_data';

import '../models/audit_log.dart';
import '../models/outbreak_report.dart';
import 'report_repository.dart';

class MockReportRepository implements ReportRepository {
  final List<OutbreakReport> _reports = [];
  final List<AuditLog> _logs = [];

  @override
  Stream<OwnReportSnapshot> watchOwnReports(String userId) =>
      const Stream.empty();

  @override
  Future<List<OutbreakReport>> fetchReports() async => List.of(_reports);

  @override
  Future<List<AuditLog>> fetchAuditLogs() async => List.of(_logs);

  @override
  String newReportId() => 'r${DateTime.now().microsecondsSinceEpoch}';

  @override
  Future<OutbreakReport> submitReport({
    String? reportId,
    required String userId,
    required String disease,
    required String symptoms,
    String? photoPath,
    Uint8List? photoBytes,
    required double latitude,
    required double longitude,
    String? locationName,
    required bool isAnonymous,
  }) async {
    await Future.delayed(const Duration(seconds: 1)); // pretend network delay

    final index = _reports.indexWhere((report) => report.id == reportId);
    if (index != -1) return _reports[index];

    final now = DateTime.now();
    final report = OutbreakReport(
      id: reportId ?? newReportId(),
      userId: userId, // always stored, even when anonymous
      disease: disease,
      symptoms: symptoms,
      photoPath: photoPath,
      photoBytes: photoBytes,
      latitude: latitude,
      longitude: longitude,
      locationName: locationName,
      isAnonymous: isAnonymous,
      createdAt: now,
    );
    _reports.add(report);

    _logs.add(
      AuditLog(
        id: 'a${_logs.length + 1}',
        reportId: report.id,
        action: 'submitted',
        performedBy: userId,
        isAnonymous: isAnonymous,
        disease: disease,
        timestamp: now,
      ),
    );
    return report;
  }

  @override
  Future<void> reviewReport({
    required String reportId,
    required String officerId,
    required bool approve,
    String? reason,
  }) async {
    final index = _reports.indexWhere((r) => r.id == reportId);
    if (index == -1) throw Exception('Report not found');

    _reports[index] = _reports[index].copyWith(
      reviewedAt: DateTime.now(),
      reviewReason: reason,
      status: approve ? ReportStatus.approved : ReportStatus.rejected,
    );

    _logs.add(
      AuditLog(
        id: 'a${_logs.length + 1}',
        reportId: reportId,
        action: approve ? 'approved' : 'rejected',
        performedBy: officerId,
        disease: _reports[index].disease,
        symptoms: _reports[index].symptoms,
        submittedAt: _reports[index].createdAt,
        reason: reason,
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Future<List<OutbreakReport>> fetchApprovedCases() async =>
      _reports.where((r) => r.status == ReportStatus.approved).toList();
}
