class PortalExportJob {
  const PortalExportJob({
    required this.id,
    required this.kind,
    required this.status,
    required this.createdAt,
    this.requestedByName,
    this.rowCount,
    this.expiresAt,
    this.errorCode,
  });

  final String id;
  final String kind;
  final String status;
  final DateTime? createdAt;
  final String? requestedByName;
  final int? rowCount;
  final DateTime? expiresAt;
  final String? errorCode;

  factory PortalExportJob.fromJson(Map<String, dynamic> json) =>
      PortalExportJob(
        id: json['job_id'] as String,
        kind: json['kind'] as String? ?? '',
        status: json['status'] as String? ?? 'queued',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
        requestedByName: json['requested_by_name'] as String?,
        rowCount: (json['row_count'] as num?)?.toInt(),
        expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? ''),
        errorCode: json['error_code'] as String?,
      );
}

abstract interface class PortalExportsClient {
  Future<List<PortalExportJob>> listJobs();
  Future<void> request(String kind);
  Future<void> cancel(String jobId);
  Future<String> download(String jobId);
  Future<bool> canRequest();
  Future<bool> canExportAudit();
}
