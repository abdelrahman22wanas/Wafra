import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/request_id.dart';
import 'portal_curation_client.dart';

class SupabasePortalCurationClient implements PortalCurationClient {
  SupabasePortalCurationClient(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PortalCurationProposal>> listProposals({
    required String kind,
    int limit = 50,
    int offset = 0,
  }) async {
    final rows = await _client.rpc(
      'portal_curation_history',
      params: {'p_kind': kind, 'p_limit': limit, 'p_offset': offset},
    );
    return (rows as List<dynamic>)
        .map(
          (row) => PortalCurationProposal.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Map<String, dynamic>?> currentRelease() async {
    final result = await _client.rpc('portal_curation_current_release');
    if (result == null) return null;
    return Map<String, dynamic>.from(result as Map);
  }

  @override
  Future<PortalCurationProposalDetail> proposalDiff(String proposalId) async {
    final result = await _client.rpc(
      'portal_curation_diff',
      params: {'p_proposal_id': proposalId},
    );
    return PortalCurationProposalDetail.fromJson(
      Map<String, dynamic>.from(result as Map),
    );
  }

  @override
  Future<String> createProposal({
    required String kind,
    required String title,
    required String rationale,
    String? baseReleaseId,
  }) async {
    final result = await _client.rpc(
      'portal_curation_proposal_create',
      params: {
        'p_kind': kind,
        'p_title': title,
        'p_rationale': rationale,
        'p_base_release_id': baseReleaseId,
        'p_request_id': newPortalRequestId(),
      },
    );
    return result as String;
  }

  @override
  Future<void> upsertItem({
    required String proposalId,
    required String itemType,
    required String matchKey,
    required Map<String, dynamic> value,
    required String rationale,
    String? sourceUrl,
  }) async {
    await _client.rpc(
      'portal_curation_item_upsert',
      params: {
        'p_proposal_id': proposalId,
        'p_item_type': itemType,
        'p_match_key': matchKey,
        'p_value': value,
        'p_rationale': rationale,
        'p_source_url': sourceUrl,
        'p_request_id': newPortalRequestId(),
      },
    );
  }

  @override
  Future<void> deleteItem(String itemId) async {
    await _client.rpc(
      'portal_curation_item_delete',
      params: {'p_item_id': itemId, 'p_request_id': newPortalRequestId()},
    );
  }

  @override
  Future<void> submit(String proposalId) async {
    await _client.rpc(
      'portal_curation_proposal_submit',
      params: {
        'p_proposal_id': proposalId,
        'p_request_id': newPortalRequestId(),
      },
    );
  }

  @override
  Future<void> withdraw(String proposalId, String note) async {
    await _client.rpc(
      'portal_curation_proposal_withdraw',
      params: {
        'p_proposal_id': proposalId,
        'p_note': note,
        'p_request_id': newPortalRequestId(),
      },
    );
  }

  @override
  Future<void> review(String proposalId, String decision, String note) async {
    await _client.rpc(
      'portal_curation_proposal_review',
      params: {
        'p_proposal_id': proposalId,
        'p_decision': decision,
        'p_note': note,
        'p_request_id': newPortalRequestId(),
      },
    );
  }

  @override
  Future<void> publish(String proposalId, String notes) async {
    await _client.rpc(
      'portal_curation_publish',
      params: {
        'p_proposal_id': proposalId,
        'p_notes': notes,
        'p_request_id': newPortalRequestId(),
      },
    );
  }
}
