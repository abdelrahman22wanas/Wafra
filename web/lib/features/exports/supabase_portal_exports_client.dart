import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/request_id.dart';
import 'portal_exports_client.dart';

class SupabasePortalExportsClient implements PortalExportsClient {
  SupabasePortalExportsClient(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PortalExportJob>> listJobs() async {
    final rows = await _client.rpc(
      'portal_export_list',
      params: {'p_limit': 50, 'p_offset': 0},
    ) as List<dynamic>;
    return rows
        .map(
          (row) =>
              PortalExportJob.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> request(String kind) async {
    final requestId = newPortalRequestId();
    if (kind == 'audit_csv') {
      await _client.rpc(
        'portal_audit_export',
        params: {'p_filters': <String, dynamic>{}, 'p_request_id': requestId},
      );
    } else {
      await _client.rpc(
        'portal_export_request',
        params: {
          'p_kind': kind,
          'p_filters': <String, dynamic>{},
          'p_request_id': requestId,
        },
      );
    }
  }

  @override
  Future<void> cancel(String jobId) async {
    await _client.rpc(
      'portal_export_cancel',
      params: {'p_job_id': jobId, 'p_request_id': newPortalRequestId()},
    );
  }

  @override
  Future<String> download(String jobId) async {
    final result = await _client.functions.invoke(
      'portal-export-download',
      body: {'job_id': jobId, 'request_id': newPortalRequestId()},
    );
    final data = Map<String, dynamic>.from(result.data as Map);
    return data['signed_url'] as String;
  }

  @override
  Future<bool> canRequest() async => (await _client.rpc(
    'portal_has_permission',
    params: {'p_permission': 'export.request'},
  )) as bool;

  @override
  Future<bool> canExportAudit() async => (await _client.rpc(
    'portal_has_permission',
    params: {'p_permission': 'export.audit'},
  )) as bool;
}
