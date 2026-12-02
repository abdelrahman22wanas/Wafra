import 'package:supabase_flutter/supabase_flutter.dart';

import 'portal_dashboard_client.dart';

class SupabasePortalDashboardClient implements PortalDashboardClient {
  SupabasePortalDashboardClient(this._client);

  final SupabaseClient _client;

  @override
  Future<Map<String, dynamic>> summary(DateTime from, DateTime to) async {
    final result = await _client.rpc(
      'portal_dashboard_summary',
      params: {'p_from': _date(from), 'p_to': _date(to)},
    );
    return Map<String, dynamic>.from(result as Map);
  }

  @override
  Future<List<Map<String, dynamic>>> coverage() async =>
      _rows(await _client.rpc('portal_dashboard_coverage'));

  @override
  Future<List<Map<String, dynamic>>> pharmacies({
    int limit = 50,
    int offset = 0,
  }) async => _rows(
    await _client.rpc(
      'portal_dashboard_pharmacy_table',
      params: {'p_limit': limit, 'p_offset': offset},
    ),
  );

  @override
  Future<List<Map<String, dynamic>>> timeSeries({
    required String metric,
    required DateTime from,
    required DateTime to,
  }) async => _rows(
    await _client.rpc(
      'portal_dashboard_timeseries',
      params: {
        'p_metric': metric,
        'p_from': _date(from),
        'p_to': _date(to),
        'p_bucket': 'day',
      },
    ),
  );

  List<Map<String, dynamic>> _rows(dynamic value) => (value as List<dynamic>)
      .map((row) => Map<String, dynamic>.from(row as Map))
      .toList(growable: false);

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
