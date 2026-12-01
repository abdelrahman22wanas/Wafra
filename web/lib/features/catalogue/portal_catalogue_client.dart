abstract interface class PortalCatalogueClient {
  Future<List<PortalCatalogueBuild>> listBuilds({int limit = 20});
  Future<List<PortalCatalogueMetric>> listQualityMetrics(String buildId);
  Future<List<PortalCatalogueIssue>> listIssues({
    String? status,
    String? issueType,
    int limit = 50,
    int offset = 0,
  });
  Future<void> createIssue({
    required String buildId,
    required String medicineId,
    required String issueType,
    required String severity,
    required String note,
  });
  Future<void> updateIssue({
    required PortalCatalogueIssue issue,
    required String status,
    String? resolvedInBuildId,
  });
}

class PortalCatalogueBuild {
  const PortalCatalogueBuild({
    required this.id,
    required this.version,
    required this.schemaVersion,
    required this.builtAt,
    this.sourceDataset,
    this.sourceLicense,
    this.rowCount,
    this.dbSizeBytes,
    this.checksum,
  });

  final String id;
  final int version;
  final int schemaVersion;
  final DateTime? builtAt;
  final String? sourceDataset;
  final String? sourceLicense;
  final int? rowCount;
  final int? dbSizeBytes;
  final String? checksum;

  factory PortalCatalogueBuild.fromJson(Map<String, dynamic> json) =>
      PortalCatalogueBuild(
        id: json['build_id'] as String,
        version: (json['catalog_data_version'] as num).toInt(),
        schemaVersion: (json['schema_version'] as num).toInt(),
        builtAt: DateTime.tryParse(json['built_at'] as String? ?? ''),
        sourceDataset: json['source_dataset'] as String?,
        sourceLicense: json['source_license'] as String?,
        rowCount: (json['row_count'] as num?)?.toInt(),
        dbSizeBytes: (json['db_size_bytes'] as num?)?.toInt(),
        checksum: json['checksum'] as String?,
      );
}

class PortalCatalogueMetric {
  const PortalCatalogueMetric({
    required this.key,
    required this.measured,
    this.value,
    this.denominator,
    this.share,
    this.note,
  });

  final String key;
  final bool measured;
  final num? value;
  final num? denominator;
  final num? share;
  final String? note;

  factory PortalCatalogueMetric.fromJson(Map<String, dynamic> json) =>
      PortalCatalogueMetric(
        key: json['metric_key'] as String? ?? '',
        measured: json['measured'] as bool? ?? false,
        value: json['metric_value'] as num?,
        denominator: json['denominator'] as num?,
        share: json['share'] as num?,
        note: json['note'] as String?,
      );
}

class PortalCatalogueIssue {
  const PortalCatalogueIssue({
    required this.id,
    required this.medicineId,
    required this.issueType,
    required this.severity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.assignedTo,
    this.assignedToName,
    this.note,
  });

  final String id;
  final String? medicineId;
  final String issueType;
  final String severity;
  final String status;
  final String? assignedTo;
  final String? assignedToName;
  final String? note;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory PortalCatalogueIssue.fromJson(Map<String, dynamic> json) =>
      PortalCatalogueIssue(
        id: json['issue_id'] as String,
        medicineId: json['medicine_id'] as String?,
        issueType: json['issue_type'] as String? ?? '',
        severity: json['severity'] as String? ?? 'minor',
        status: json['status'] as String? ?? 'open',
        assignedTo: json['assigned_to'] as String?,
        assignedToName: json['assigned_to_name'] as String?,
        note: json['note'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
        updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      );
}
