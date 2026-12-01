import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/request_id.dart';
import 'portal_catalogue_client.dart';

class SupabasePortalCatalogueClient implements PortalCatalogueClient {
  SupabasePortalCatalogueClient(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PortalCatalogueBuild>> listBuilds({int limit = 20}) async {
    final rows = await _client.rpc(
      'portal_catalogue_builds',
      params: {'p_limit': limit},
    );
    return (rows as List<dynamic>)
        .map(
          (row) => PortalCatalogueBuild.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<PortalCatalogueMetric>> listQualityMetrics(String buildId) async {
    final rows = await _client.rpc(
      'portal_catalogue_quality',
      params: {'p_build_id': buildId},
    );
    return (rows as List<dynamic>)
        .map(
          (row) => PortalCatalogueMetric.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<PortalCatalogueIssue>> listIssues({
    String? status,
    String? issueType,
    int limit = 50,
    int offset = 0,
  }) async {
    final rows = await _client.rpc(
      'portal_catalogue_issue_list',
      params: {
        'p_status': status,
        'p_issue_type': issueType,
        'p_limit': limit,
        'p_offset': offset,
      },
    );
    return (rows as List<dynamic>)
        .map(
          (row) => PortalCatalogueIssue.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> createIssue({
    required String buildId,
    required String medicineId,
    required String issueType,
    required String severity,
    required String note,
  }) async {
    await _client.rpc(
      'portal_catalogue_issue_create',
      params: {
        'p_build_id': buildId,
        'p_medicine_id': medicineId,
        'p_issue_type': issueType,
        'p_severity': severity,
        'p_note': note,
        'p_request_id': newPortalRequestId(),
      },
    );
  }

  @override
  Future<void> updateIssue({
    required PortalCatalogueIssue issue,
    required String status,
    String? resolvedInBuildId,
  }) async {
    await _client.rpc(
      'portal_catalogue_issue_update',
      params: {
        'p_issue_id': issue.id,
        'p_status': status,
        'p_severity': issue.severity,
        'p_assigned_to': issue.assignedTo,
        'p_note': issue.note,
        'p_resolved_in_build_id': resolvedInBuildId,
        'p_expected_updated_at': issue.updatedAt?.toIso8601String(),
        'p_request_id': newPortalRequestId(),
      },
    );
  }
}
