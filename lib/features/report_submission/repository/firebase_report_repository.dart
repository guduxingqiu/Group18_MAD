import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/utils/area_utils.dart';
import '../models/audit_log.dart';
import '../models/outbreak_report.dart';
import 'report_repository.dart';

import 'dart:async';

class FirebaseReportRepository implements ReportRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Photos are stored inside the report document. Firestore allows 1 MiB per
  // document, and base64 adds about 33%, so keep the raw photo small.
  static const _maxPhotoBytes = 400 * 1024;
  static const _sendTimeout = Duration(seconds: 12);

  @override
  String newReportId() => _db.collection('reports').doc().id;

  Future<String> _role() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return 'none';
    final doc = await _db.collection('users').doc(uid).get();
    return (doc.data()?['role'] as String?) ?? 'public';
  }

  Future<String?> _username(String uid) async {
    final profile = await _db
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_sendTimeout);
    final name = profile.data()?['name'];
    return name is String && name.trim().isNotEmpty && name != uid
        ? name
        : null;
  }

  ReportException _friendly(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return const ReportException('You do not have permission to do that');
      case 'unavailable':
        return const ReportOfflineException();
      default:
        return const ReportException('Server error. Please try again.');
    }
  }

  OutbreakReport _reportFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final photo = d['photoBase64'] as String?;
    return OutbreakReport(
      id: doc.id,
      reviewedAt: (d['reviewedAt'] as Timestamp?)?.toDate(),
      reviewReason: d['reviewReason'] as String?,
      userId: d['userId'] as String? ?? '',
      reporterName: d['isAnonymous'] == false
          ? d['reporterName'] as String?
          : null,
      disease: d['disease'] as String? ?? '',
      symptoms: d['symptoms'] as String? ?? '',
      photoBytes: photo == null ? null : base64Decode(photo),
      latitude: (d['latitude'] as num).toDouble(),
      longitude: (d['longitude'] as num).toDouble(),
      locationName: d['locationName'] as String?,
      isAnonymous: d['isAnonymous'] as bool? ?? false,
      status: ReportStatus.values.firstWhere(
        (s) => s.name == d['status'],
        orElse: () => ReportStatus.pending,
      ),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  @override
  Stream<OwnReportSnapshot> watchOwnReports(String userId) => _db
      .collection('reports')
      .where('userId', isEqualTo: userId)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => (
          reports: snapshot.docs
              .where((doc) => !doc.metadata.hasPendingWrites)
              .map(_reportFromDoc)
              .toList(),
          fromServer: !snapshot.metadata.isFromCache,
        ),
      );

  @override
  Future<List<OutbreakReport>> fetchReports() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return [];
    try {
      final role = await _role();
      Query<Map<String, dynamic>> q = _db.collection('reports');
      // The rules only allow officers to read everything. Everyone else
      // may only query their own reports, so the query must say so.
      if (role != 'healthOfficer') q = q.where('userId', isEqualTo: uid);

      final snap = await q.get();
      final list = snap.docs.map(_reportFromDoc).toList();
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    } on FirebaseException catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Future<List<OutbreakReport>> fetchApprovedCases() async {
    if (_auth.currentUser == null) return [];
    try {
      final role = await _role();

      if (role == 'healthOfficer') {
        final snap = await _db
            .collection('reports')
            .where('status', isEqualTo: 'approved')
            .get();
        return snap.docs.map(_reportFromDoc).toList();
      }

      // Public and admin: area-level cases only. No user ID, no exact position.
      final snap = await _db.collection('public_cases').get();
      return snap.docs.map((doc) {
        final d = doc.data();
        return OutbreakReport(
          id: doc.id,
          userId: '',
          disease: d['disease'] as String? ?? '',
          symptoms: '',
          latitude: (d['areaLat'] as num).toDouble(),
          longitude: (d['areaLng'] as num).toDouble(),
          status: ReportStatus.approved,
          createdAt:
              (d['approvedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    } on FirebaseException catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Future<List<AuditLog>> fetchAuditLogs() async {
    if (_auth.currentUser == null) return [];
    try {
      final role = await _role();
      if (role != 'healthOfficer' && role != 'admin') return [];

      // Oldest first, because the audit screen reverses the list itself.
      final snap = await _db
          .collection('audit_logs')
          .orderBy('timestamp')
          .get();
      return snap.docs.map((doc) {
        final d = doc.data();
        return AuditLog(
          id: doc.id,
          reportId: d['reportId'] as String? ?? '',
          action: d['action'] as String? ?? '',
          hasImage: d['hasImage'] as bool?,
          fromRole: d['fromRole'] as String?,
          toRole: d['toRole'] as String?,
          targetName: d['targetName'] as String?,
          performedBy: d['performedBy'] as String? ?? '',
          isAnonymous: d['isAnonymous'] as bool?,
          actorName: d['action'] == 'submitted' && d['isAnonymous'] != false
              ? null
              : d['actorName'] as String?,
          disease: d['disease'] as String?,
          symptoms: d['symptoms'] as String?,
          submittedAt: (d['submittedAt'] as Timestamp?)?.toDate(),
          reason: d['reason'] as String?,
          timestamp: (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    } on FirebaseException catch (e) {
      throw _friendly(e);
    }
  }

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
    if (photoBytes != null && photoBytes.length > _maxPhotoBytes) {
      throw const ReportException(
        'The photo is too large. Please choose a smaller one.',
      );
    }

    try {
      final reportRef = _db
          .collection('reports')
          .doc(reportId ?? newReportId());
      final logRef = _db
          .collection('audit_logs')
          .doc('submitted-${reportRef.id}');

      final name = isAnonymous ? null : await _username(userId);
      final result = OutbreakReport(
        reporterName: name,
        id: reportRef.id,
        userId: userId,
        disease: disease,
        symptoms: symptoms,
        photoBytes: photoBytes,
        latitude: latitude,
        longitude: longitude,
        locationName: locationName,
        isAnonymous: isAnonymous,
        createdAt: DateTime.now(),
      );

      // Retry safety: an earlier attempt may have reached the server already.
      if (reportId != null) {
        final existing = await reportRef
            .get(const GetOptions(source: Source.server))
            .timeout(_sendTimeout);
        if (existing.metadata.hasPendingWrites) {
          throw const ReportOfflineException();
        }
        if (existing.exists) return result;
      }

      final batch = _db.batch();
      batch.set(reportRef, {
        'userId': userId,
        'reporterName': ?name,
        'disease': disease,
        'symptoms': symptoms,
        if (photoBytes != null) 'photoBase64': base64Encode(photoBytes),
        'latitude': latitude,
        'longitude': longitude,
        'locationName': locationName,
        'isAnonymous': isAnonymous,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(logRef, {
        'reportId': reportRef.id,
        'action': 'submitted',
        'hasImage': photoBytes != null,
        'performedBy': userId,
        'isAnonymous': isAnonymous,
        'actorName': ?name,
        'disease': disease,
        'timestamp': FieldValue.serverTimestamp(),
      });
      await batch.commit().timeout(_sendTimeout);

      return result;
    } on TimeoutException {
      throw const ReportOfflineException();
    } on FirebaseException catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Future<void> reviewReport({
    required String reportId,
    required String officerId,
    required bool approve,
    String? reason,
  }) async {
    try {
      final reportRef = _db.collection('reports').doc(reportId);
      final logRef = _db.collection('audit_logs').doc();
      final officerName = await _username(officerId);
      final status = approve ? 'approved' : 'rejected';

      Future<void> recordDecision({required bool shareReason}) =>
          _db.runTransaction<void>((transaction) async {
            final snapshot = await transaction.get(reportRef);
            final data = snapshot.data();
            if (data == null) throw const ReportException('Report not found');
            if (data['status'] != 'pending') {
              throw const ReportException(
                'This report has already been reviewed',
              );
            }

            transaction.update(reportRef, {
              'status': status,
              'reviewedBy': officerId,
              if (shareReason) 'reviewReason': ?reason,
              'reviewedAt': FieldValue.serverTimestamp(),
            });

            transaction.set(logRef, {
              'reportId': reportId,
              'action': status,
              'hasImage': data['photoBase64'] != null,
              'isAnonymous': data['isAnonymous'],
              'performedBy': officerId,
              'actorName': ?officerName,
              'disease': data['disease'],
              'symptoms': data['symptoms'],
              'submittedAt': data['createdAt'],
              'reason': ?reason,
              'timestamp': FieldValue.serverTimestamp(),
            });

            if (approve) {
              final lat = (data['latitude'] as num).toDouble();
              final lng = (data['longitude'] as num).toDouble();
              final center = areaCenter(lat, lng);
              transaction.set(_db.collection('public_cases').doc(reportId), {
                'disease': data['disease'],
                'areaKey': areaKey(lat, lng),
                'areaLat': center.latitude,
                'areaLng': center.longitude,
                'approvedAt': FieldValue.serverTimestamp(),
              });
            }
          }, timeout: _sendTimeout);
      try {
        await recordDecision(shareReason: true);
      } on FirebaseException catch (e) {
        // Older deployments restrict report edits to the original review fields.
        // Keep the reason in the staff log until the new rules are deployed.
        if (e.code != 'permission-denied' || reason == null) rethrow;
        await recordDecision(shareReason: false);
      }
    } on TimeoutException {
      throw const ReportException(
        'Could not confirm the decision. Refresh and try again.',
      );
    } on FirebaseException catch (e) {
      throw _friendly(e);
    }
  }
}
