class AuditLog {
  final String id;
  final String reportId;
  final String action; // submitted / approved / rejected
  final String
  performedBy; // user id (always the real id, even for anonymous reports)
  final String? actorName;
  final bool? isAnonymous;
  final String? disease;
  final bool? hasImage;
  final String? fromRole, toRole, targetName;
  final String? symptoms;
  final DateTime? submittedAt;
  final String? reason;
  final DateTime timestamp;

  const AuditLog({
    required this.id,
    required this.reportId,
    required this.action,
    required this.performedBy,
    this.reason,
    this.actorName,
    this.isAnonymous,
    this.disease,
    this.hasImage,
    this.fromRole,
    this.toRole,
    this.targetName,
    this.symptoms,
    this.submittedAt,
    required this.timestamp,
  });
}
