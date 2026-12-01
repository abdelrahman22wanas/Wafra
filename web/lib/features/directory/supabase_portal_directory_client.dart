import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/request_id.dart';
import 'portal_directory_client.dart';

class SupabasePortalDirectoryClient implements PortalDirectoryClient {
  SupabasePortalDirectoryClient(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PortalPharmacy>> listPharmacies({
    int limit = 100,
    int offset = 0,
  }) async {
    final rows = await _client.rpc(
      'portal_directory_list',
      params: {'p_limit': limit, 'p_offset': offset},
    );
    return (rows as List<dynamic>)
        .map(
          (row) =>
              PortalPharmacy.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> setPharmacyVerified({
    required String pharmacyId,
    required bool verified,
    required String reason,
  }) async {
    await _client.rpc(
      'portal_pharmacy_verify',
      params: {
        'p_pharmacy_id': pharmacyId,
        'p_verified': verified,
        'p_reason': reason,
        'p_request_id': newPortalRequestId(),
      },
    );
  }
}
