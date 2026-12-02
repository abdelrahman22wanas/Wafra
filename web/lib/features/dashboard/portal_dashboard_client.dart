abstract interface class PortalDashboardClient {
  Future<Map<String, dynamic>> summary(DateTime from, DateTime to);
  Future<List<Map<String, dynamic>>> coverage();
  Future<List<Map<String, dynamic>>> pharmacies({
    int limit = 50,
    int offset = 0,
  });
  Future<List<Map<String, dynamic>>> timeSeries({
    required String metric,
    required DateTime from,
    required DateTime to,
  });
}
