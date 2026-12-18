import 'dart:typed_data';

enum ReportStatus { pending, approved, rejected }

class OutbreakReport {
  final String id;
  final String userId;
  final String? reporterName;
  final String disease;
  final String symptoms;
  final String? photoPath;
  final Uint8List? photoBytes;
  final double latitude;
  final double longitude;
  final String? locationName;
  final bool isAnonymous;
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewReason;

  const OutbreakReport({
    required this.id,
    required this.userId,
    this.reporterName,
    required this.disease,
    required this.symptoms,
    this.photoPath,
    this.photoBytes,
    required this.latitude,
    required this.longitude,
    this.locationName,
    this.isAnonymous = false,
    this.status = ReportStatus.pending,
    required this.createdAt,
    this.reviewedAt,
    this.reviewReason,
  });

  factory OutbreakReport.fromJson(Map<String, dynamic> json) => OutbreakReport(
    reviewedAt: DateTime.tryParse(json['reviewedAt'] as String? ?? ''),
    reviewReason: json['reviewReason'] as String?,
    id: json['id'] as String,
    userId: json['userId'] as String,
    reporterName: json['isAnonymous'] == false
        ? json['reporterName'] as String?
        : null,
    disease: json['disease'] as String,
    symptoms: json['symptoms'] as String,
    photoPath: json['photoPath'] as String?,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    locationName: json['locationName'] as String?,
    isAnonymous: json['isAnonymous'] as bool? ?? false,
    status: ReportStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => ReportStatus.pending,
    ),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'reviewedAt': ?reviewedAt?.toIso8601String(),
    'reviewReason': ?reviewReason,
    'userId': userId,
    if (!isAnonymous) 'reporterName': reporterName,
    'disease': disease,
    'symptoms': symptoms,
    'photoPath': photoPath,
    'latitude': latitude,
    'longitude': longitude,
    'locationName': locationName,
    'isAnonymous': isAnonymous,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  OutbreakReport copyWith({
    ReportStatus? status,
    DateTime? reviewedAt,
    String? reviewReason,
  }) => OutbreakReport(
    id: id,
    reviewedAt: reviewedAt ?? this.reviewedAt,
    reviewReason: reviewReason ?? this.reviewReason,
    userId: userId,
    reporterName: isAnonymous ? null : reporterName,
    disease: disease,
    symptoms: symptoms,
    photoPath: photoPath,
    photoBytes: photoBytes,
    latitude: latitude,
    longitude: longitude,
    locationName: locationName,
    isAnonymous: isAnonymous,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}
