import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/request_id.dart';
import 'portal_approvals_client.dart';

class SupabasePortalApprovalsClient implements PortalApprovalsClient {
  SupabasePortalApprovalsClient(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PortalApproval>> listApprovals({
    required String status,
    String? query,
    int limit = 50,
    int offset = 0,
  }) async {
    final rows = await _client.rpc(
      'portal_approvals_queue',
      params: {
        'p_status': status,
        'p_query': query,
        'p_limit': limit,
        'p_offset': offset,
      },
    );
    return (rows as List<dynamic>)
        .map(
          (row) =>
              PortalApproval.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> decide({
    required String profileId,
    required String decision,
    String? pharmacyId,
    required String note,
  }) async {
    await _client.rpc(
      'portal_approval_decide',
      params: {
        'p_profile_id': profileId,
        'p_decision': decision,
        'p_pharmacy_id': pharmacyId,
        'p_note': note,
        'p_request_id': newPortalRequestId(),
        'p_expected_updated_at': null,
      },
    );
  }
}
