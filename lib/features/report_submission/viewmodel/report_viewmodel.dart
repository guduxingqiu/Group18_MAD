import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_strings.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/database/local_db.dart';
import '../../../core/database/pending_report_queue.dart';
import '../../notifications/viewmodel/local_notification_service.dart';
import '../models/audit_log.dart';
import '../models/outbreak_report.dart';
import '../repository/report_repository.dart';

class ReportViewModel extends ChangeNotifier {
  final ReportRepository _repo;

  ReportViewModel(this._repo, {this.languageCode});

  final String Function()? languageCode;

  final ImagePicker _picker = ImagePicker();

  // Data cached from the repository
  List<OutbreakReport> _reports = [];
  List<AuditLog> _auditLogs = [];
  List<OutbreakReport>? _approved;
  bool get hasLoadedCases => _approved != null;
  String? _caseError;
  String? get caseError => _caseError;
  Map<String, int> get approvedByDisease {
    final counts = <String, int>{};
    for (final r in approvedReports) {
      counts[r.disease] = (counts[r.disease] ?? 0) + 1;
    }
    return counts;
  }

  // Form state
  final PendingReportQueue _queue = PendingReportQueue();
  String? _userId;
  int _session = 0;
  final LocalDb _localDb = const LocalDb();
  List<PendingReport> _unsent = [];
  List<OutbreakReport>? _ownReports;
  bool _hasLoadedReports = false;
  StreamSubscription<void>? _reportSubscription;
  Timer? _retryTimer;
  bool _foreground = false;

  int get pendingCount => _unsent.length;
  List<PendingReport> get unsentReports => List.unmodifiable(_unsent);
  bool get hasLoadedHistory => _ownReports != null || _hasLoadedReports;
  String? historyError;
  String? syncError;

  List<OutbreakReport> get ownReports {
    final unsentIds = _unsent.map((report) => report.id).toSet();
    return (_ownReports ?? _reports)
        .where(
          (report) =>
              report.userId == _userId && !unsentIds.contains(report.id),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  bool isSyncing = false;
  bool lastSubmitQueued = false;
  String? selectedDisease;
  bool isAnonymous = false;
  Uint8List? photoBytes;
  String? photoPath;
  double? latitude;
  double? longitude;
  String? locationName;

  bool isLocating = false;
  bool isSubmitting = false;
  String? errorMessage;

  List<OutbreakReport> get reports => List.unmodifiable(_reports);
  List<AuditLog> get auditLogs => List.unmodifiable(_auditLogs);
  List<OutbreakReport> get pendingReports =>
      _reports.where((r) => r.status == ReportStatus.pending).toList();
  List<OutbreakReport> get approvedReports => _approved ?? const [];

  /// Call after signing in or restoring the saved session.
  Future<void> onLogin(String userId) async {
    if (_userId == userId) return;
    if (_userId != null) clear();
    final session = ++_session;
    _userId = userId;
    final prefs = await SharedPreferences.getInstance();
    if (session != _session) return;
    isAnonymous = prefs.getBool('anonymous:$userId') ?? false;

    await _refreshPendingQueue();
    if (_session != session) return;
    _reportSubscription = _repo
        .watchOwnReports(userId)
        .asyncMap((snapshot) => _onOwnReports(userId, session, snapshot))
        .listen(
          null,
          onError: (Object error, StackTrace stackTrace) {
            if (_session != session) return;
            _ownReports = null;
            historyError =
                'Live report updates are unavailable. Pull down to refresh.';
            notifyListeners();
          },
        );

    await loadAll();
    if (_session == session) await syncPending();
  }

  Future<void> _onOwnReports(
    String userId,
    int session,
    OwnReportSnapshot snapshot,
  ) async {
    if (_session != session) return;
    _ownReports = snapshot.reports;
    historyError = null;
    notifyListeners();

    if (!snapshot.fromServer) return;
    if (_foreground && pendingCount > 0) unawaited(syncPending());
    if (!LocalNotificationService.supportsDeviceAlerts) return;

    final decisions = snapshot.reports
        .where(
          (report) =>
              report.userId == userId && report.status != ReportStatus.pending,
        )
        .toList();
    if (decisions.isEmpty) return;

    try {
      final delivered = await _localDb.deliveredReviews(userId);
      final updates = decisions
          .where(
            (report) =>
                !delivered.contains('${report.id}:${report.status.name}'),
          )
          .toList();
      if (updates.isEmpty || _session != session) return;
      if (!await _localDb.reviewAlertsEnabled(userId)) return;
      await LocalNotificationService.init();
      if (!await _localDb.reviewAlertsEnabled(userId) || _session != session) {
        return;
      }

      final approved = updates
          .where((r) => r.status == ReportStatus.approved)
          .length;
      final rejected = updates.length - approved;
      final language = languageCode?.call() ?? 'en';
      final summary = [
        if (approved > 0)
          trForLanguage(language, '{count} approved', {'count': approved}),
        if (rejected > 0)
          trForLanguage(language, '{count} rejected', {'count': rejected}),
      ].join(language == 'zh' ? '，' : ', ');
      await LocalNotificationService.showReportDecision(
        trForLanguage(
          language,
          '{summary}. Open My reports to see your results.',
          {'summary': summary},
        ),
        language: language,
      );
      delivered.addAll(
        updates.map((report) => '${report.id}:${report.status.name}'),
      );
      await _localDb.saveDeliveredReviews(userId, delivered);
    } catch (error) {
      // A device notification failure must not interrupt live report history.
      debugPrint(
        'Could not display a report review notification (${error.runtimeType}).',
      );
    }
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    _updateRetryTimer();
    if (foreground && pendingCount > 0) unawaited(syncPending());
  }

  void _updateRetryTimer() {
    if (!_foreground || pendingCount == 0) {
      _retryTimer?.cancel();
      _retryTimer = null;
      return;
    }
    _retryTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(syncPending()),
    );
  }

  Future<void> _refreshPendingQueue() async {
    final uid = _userId;
    if (uid == null) return;
    final session = _session;
    try {
      final items = await _queue.forUser(uid);
      if (_session != session) return;
      _unsent = items;
      _updateRetryTimer();
    } catch (_) {
      if (_session != session) return;
      syncError = 'Could not read reports saved on this device.';
    }
    notifyListeners();
  }

  /// Sends pending reports with their original IDs and removes only confirmed writes.
  Future<void> syncPending() async {
    final uid = _userId;
    if (uid == null || isSyncing || pendingCount == 0) return;

    final session = _session;
    isSyncing = true;
    syncError = null;
    notifyListeners();

    var sent = 0;
    try {
      for (final item in await _queue.forUser(uid)) {
        if (_session != session) break;
        try {
          await _repo.submitReport(
            reportId: item.id,
            userId: item.userId,
            disease: item.disease,
            symptoms: item.symptoms,
            photoBytes: item.photoBytes,
            latitude: item.latitude,
            longitude: item.longitude,
            locationName: item.locationName,
            isAnonymous: item.isAnonymous,
          );
          await _queue.remove(item.id);
          sent++;
        } on ReportOfflineException {
          if (_session == session) {
            syncError ??= 'Offline. Reports are still saved on this device.';
          }
          break;
        } on ReportException catch (error) {
          if (_session == session) syncError = error.message;
        }
      }
    } catch (_) {
      if (_session == session) syncError = 'Could not sync reports. Try again.';
    } finally {
      if (_session == session) {
        await _refreshPendingQueue();
        if (_session == session) {
          isSyncing = false;
          notifyListeners();
        }
      }
    }
    if (sent > 0 && _session == session) await loadAll();
  }

  void _resetForm() {
    selectedDisease = null;

    photoBytes = null;
    photoPath = null;
    latitude = null;
    longitude = null;
    locationName = null;
  }

  Future<void> loadAll() async {
    final session = _session;
    var loadedCases = false;
    _caseError = null;
    try {
      final reports = await _repo.fetchReports();
      if (session != _session) return;
      _reports = reports;
      _hasLoadedReports = true;
      final approved = await _repo.fetchApprovedCases();
      if (session != _session) return;
      _approved = List.unmodifiable(approved);
      loadedCases = true;
      notifyListeners();
      final auditLogs = await _repo.fetchAuditLogs();
      if (session != _session) return;
      _auditLogs = auditLogs;
      errorMessage = null;
    } on ReportException catch (e) {
      if (session != _session) return;
      errorMessage = e.message;
    } catch (_) {
      if (session != _session) return;
      errorMessage = 'Could not load reports';
    }
    if (!loadedCases) _caseError = errorMessage;
    notifyListeners();
  }

  /// Call on logout so the next person on this device never sees old data.
  void clear() {
    _session++;
    _userId = null;
    isAnonymous = false;
    unawaited(_reportSubscription?.cancel());
    _reportSubscription = null;
    _unsent = [];
    _ownReports = null;
    _hasLoadedReports = false;
    historyError = null;
    syncError = null;
    isSyncing = false;
    _updateRetryTimer();
    _reports = [];
    _approved = null;
    _caseError = null;
    _auditLogs = [];
    _resetForm();
    isLocating = false;
    isSubmitting = false;
    lastSubmitQueued = false;
    errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _session++;
    _retryTimer?.cancel();
    unawaited(_reportSubscription?.cancel());
    super.dispose();
  }

  Future<void> reviewReport({
    required String reportId,
    required String officerId,
    required bool approve,
    String? reason,
  }) async {
    try {
      await _repo.reviewReport(
        reportId: reportId,
        officerId: officerId,
        approve: approve,
        reason: reason,
      );
      await loadAll();
    } on ReportException catch (e) {
      errorMessage = e.message;
      notifyListeners();
    } catch (e) {
      errorMessage = 'Could not update the report';
      notifyListeners();
    }
  }

  void setDisease(String? value) {
    selectedDisease = value;
    notifyListeners();
  }

  void setAnonymous(bool value) {
    isAnonymous = value;
    final uid = _userId;
    if (uid != null)
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setBool('anonymous:$uid', value),
        ),
      );
    notifyListeners();
  }

  Future<void> pickPhoto(ImageSource source) async {
    final session = _session;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 60,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (session != _session) return;
      photoBytes = bytes;
      photoPath = file.path;
      notifyListeners();
    } catch (e) {
      if (session != _session) return;
      errorMessage = 'Could not load the photo';
      notifyListeners();
    }
  }

  void removePhoto() {
    photoBytes = null;
    photoPath = null;
    notifyListeners();
  }

  Future<String?> _lookupPlaceName(double lat, double lng) async {
    try {
      final res = await Dio().get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': lat,
          'lon': lng,
          'zoom': 18,
          'accept-language': 'en',
        },
        options: Options(
          headers: {'User-Agent': 'WhatTheHealth-StudentProject/1.0'},
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      final name = res.data['display_name'] as String?;
      if (name != null && name.isNotEmpty) return name;
    } catch (_) {}
    return null; // the form shows coordinates instead
  }

  Future<void> fetchLocation({bool automatic = false}) async {
    if (isLocating || isSubmitting) return;
    latitude = null;
    longitude = null;
    locationName = null;
    final session = _session;
    isLocating = true;
    errorMessage = null;
    notifyListeners();

    try {
      var permission = await Geolocator.checkPermission();
      if (session != _session) return;
      if (automatic &&
          permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (session == _session)
          errorMessage = 'Location services are turned off';
        return;
      }
      if (session != _session) return;
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (session == _session)
          errorMessage = 'Location permission was denied';
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (session != _session) return;
      final place = await _lookupPlaceName(
        pos.latitude,
        pos.longitude,
      ).timeout(const Duration(seconds: 8), onTimeout: () => null);
      if (session != _session) return;
      latitude = pos.latitude;
      longitude = pos.longitude;
      locationName = place;
    } on LocationServiceDisabledException {
      if (session == _session)
        errorMessage = 'Location services are turned off';
    } on PermissionDeniedException {
      if (session == _session) errorMessage = 'Location permission was denied';
    } catch (_) {
      if (session == _session)
        errorMessage = 'Could not get your location. Try again.';
    } finally {
      if (session == _session) {
        isLocating = false;
        notifyListeners();
      }
    }
  }

  Future<bool> submitReport({
    required String userId,
    required String symptoms,
  }) async {
    if (isSubmitting) return false;

    final disease = selectedDisease;
    final lat = latitude;
    final lng = longitude;
    if (disease == null || lat == null || lng == null) {
      errorMessage = 'Please choose a disease and get your location';
      notifyListeners();
      return false;
    }

    final session = _session;
    final path = photoPath;
    final bytes = photoBytes;
    final place = locationName;
    final anonymous = isAnonymous;
    isSubmitting = true;
    errorMessage = null;
    lastSubmitQueued = false;
    notifyListeners();

    try {
      final id = _repo.newReportId();
      try {
        await _repo.submitReport(
          reportId: id,
          userId: userId,
          disease: disease,
          symptoms: symptoms,
          photoPath: path,
          photoBytes: bytes,
          latitude: lat,
          longitude: lng,
          locationName: place,
          isAnonymous: anonymous,
        );
      } on ReportOfflineException {
        final saved = await _queue.add(
          PendingReport(
            id: id,
            userId: userId,
            disease: disease,
            symptoms: symptoms,
            photoBytes: bytes,
            latitude: lat,
            longitude: lng,
            locationName: place,
            isAnonymous: anonymous,
            queuedAt: DateTime.now(),
          ),
        );
        if (session != _session) return false;
        if (!saved) {
          errorMessage = 'You have too many unsent reports. Connect to the internet so they can be sent first.';
          return false;
        }
        lastSubmitQueued = true;
        await _refreshPendingQueue();
        if (session != _session) return false;
        _resetForm();
        return true;
      }

      if (session != _session) return false;
      await loadAll();
      if (session != _session) return false;
      _resetForm();
      syncPending();
      return true;
    } on ReportException catch (e) {
      if (session == _session) errorMessage = e.message;
      return false;
    } catch (_) {
      if (session == _session) {
        errorMessage = 'Could not submit the report. Please try again.';
      }
      return false;
    } finally {
      if (session == _session) {
        isSubmitting = false;
        notifyListeners();
      }
    }
  }
}
