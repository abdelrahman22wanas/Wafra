import 'package:flutter/material.dart';

import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import 'portal_dashboard_client.dart';

class PortalDashboardPage extends StatefulWidget {
  const PortalDashboardPage({required this.client, super.key});
  final PortalDashboardClient? client;

  @override
  State<PortalDashboardPage> createState() => _PortalDashboardPageState();
}

class _PortalDashboardPageState extends State<PortalDashboardPage> {
  int _days = 30;
  bool _loading = true;
  String? _error;
  String _metric = 'disputes_active';
  List<Map<String, dynamic>> _series = const [];
  Map<String, dynamic> _summary = const {};
  List<Map<String, dynamic>> _coverage = const [];
  List<Map<String, dynamic>> _pharmacies = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = widget.client;
    if (client == null) {
      setState(() {
        _loading = false;
        _error = 'unavailable';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final to = DateTime.now();
    final from = DateTime(
      to.year,
      to.month,
      to.day,
    ).subtract(Duration(days: _days - 1));
    try {
      final results = await Future.wait([
        client.summary(from, to),
        client.coverage(),
        client.pharmacies(limit: 50),
        client.timeSeries(metric: _metric, from: from, to: to),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as Map<String, dynamic>;
        _coverage = results[1] as List<Map<String, dynamic>>;
        _pharmacies = results[2] as List<Map<String, dynamic>>;
        _series = results[3] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'load';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        key: const Key('portalDashboardPage'),
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            ar ? 'لوحة المؤشرات' : 'Dashboard',
            key: const Key('portalPageTitle'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: PortalColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DropdownButton<int>(
              key: const Key('dashboardDateRange'),
              value: _days,
              items: [7, 30, 90]
                  .map(
                    (days) => DropdownMenuItem(
                      value: days,
                      child: Text(ar ? '$days يوم' : '$days days'),
                    ),
                  )
                  .toList(),
              onChanged: _loading
                  ? null
                  : (days) {
                      if (days != null) {
                        setState(() => _days = days);
                        _load();
                      }
                    },
            ),
          ),
          if (_error != null)
            _DashboardMessage(
              message: _error == 'unavailable'
                  ? l10n.portalPreviewBanner
                  : l10n.catalogueLoadError,
              onRetry: _error == 'unavailable' ? null : _load,
            )
          else if (_loading)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final card
                    in (_summary['cards'] as List<dynamic>? ?? const []))
                  _MetricCard(
                    card: Map<String, dynamic>.from(card as Map),
                    ar: ar,
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              ar ? 'الاتجاه اليومي' : 'Daily trend',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            DropdownButton<String>(
              key: const Key('dashboardMetric'),
              value: _metric,
              items:
                  [
                        (
                          'disputes_active',
                          ar ? 'البلاغات النشطة' : 'Active disputes',
                        ),
                        ('alerts_created', ar ? 'التنبيهات' : 'Alerts created'),
                        (
                          'verifications_decided',
                          ar ? 'قرارات التحقق' : 'Verification decisions',
                        ),
                        (
                          'stock_updates',
                          ar ? 'تحديثات المخزون' : 'Stock updates',
                        ),
                        (
                          'portal_actions',
                          ar ? 'نشاط البوابة' : 'Portal actions',
                        ),
                      ]
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.$1,
                          child: Text(entry.$2),
                        ),
                      )
                      .toList(),
              onChanged: _loading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _metric = value);
                        _load();
                      }
                    },
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final point in _series)
                    SizedBox(
                      width: 96,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Text(
                                _shortDate(
                                  point['bucket_start'] as String? ?? '',
                                ),
                              ),
                              Text(
                                point['suppressed'] == true
                                    ? '—'
                                    : point['value']?.toString() ?? '—',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              ar ? 'تغطية البيانات' : 'Data coverage',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final row in _coverage) _CoverageRow(row: row),
            const SizedBox(height: 24),
            Text(
              ar ? 'مؤشرات الصيدليات التشغيلية' : 'Pharmacy operations',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final row in _pharmacies) _PharmacyRow(row: row, ar: ar),
          ],
        ],
      ),
    );
  }

  String _shortDate(String value) =>
      value.length >= 10 ? value.substring(5, 10) : value;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.card, required this.ar});
  final Map<String, dynamic> card;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final id = card['id'] as String? ?? '';
    final suppressed = card['suppressed'] as bool? ?? false;
    final value = card['value'];
    final title = _metricTitle(id, ar);
    final coverage = card['coverage_pct'];
    final numerator = card['numerator'];
    final den = card['denominator'];
    final noEligibleData = den is num && den == 0;
    return SizedBox(
      width: 270,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Text(
                suppressed
                    ? '—'
                    : noEligibleData
                    ? (ar ? 'لا توجد بيانات مؤهلة' : 'No eligible data')
                    : value?.toString() ?? (ar ? 'غير مقاس' : 'Not measured'),
                key: Key('dashboardMetric_$id'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                suppressed
                    ? (ar
                          ? 'التغطية محجوبة (<${card['min_group_size']})'
                          : 'Coverage suppressed (<${card['min_group_size']})')
                    : coverage == null
                    ? (ar ? 'لا توجد بيانات مؤهلة' : 'No eligible data')
                    : '${ar ? 'التغطية' : 'Coverage'} ${coverage}%${numerator == null || den == null ? '' : ' ($numerator/$den)'}',
              ),
              if (!suppressed && coverage is num && coverage < 50)
                Chip(label: Text(ar ? 'بيانات جزئية' : 'Partial data'))
              else if (!suppressed && coverage is num && coverage < 80)
                Chip(label: Text(ar ? 'تغطية منخفضة' : 'Low coverage')),
              if (card['window'] != null)
                Text('${ar ? 'الفترة' : 'Window'}: ${card['window']}'),
              if (card['as_of'] != null)
                Text(
                  '${ar ? 'حتى' : 'As of'}: ${(card['as_of'] as String).split('T').first}',
                ),
              if (card['age_days'] != null)
                Text(
                  '${ar ? 'العمر' : 'Age'}: ${card['age_days']} ${ar ? 'يوم' : 'days'}',
                ),
              for (final detail
                  in card['details'] as List<dynamic>? ?? const [])
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${detail['label'] ?? detail['key'] ?? detail['reason'] ?? ''}: ${detail['suppressed'] == true ? '—' : detail['value'] ?? detail['share'] ?? '—'}',
                  ),
                ),
              if ((card['suppressed_groups'] as num? ?? 0) > 0)
                Text(
                  ar
                      ? 'مجموعات محجوبة: ${card['suppressed_groups']}'
                      : 'Suppressed groups: ${card['suppressed_groups']}',
                ),
              if (card['lag_minutes'] is num &&
                  (card['lag_minutes'] as num) > 60)
                Chip(label: Text(ar ? 'بيانات قديمة' : 'Stale data')),
            ],
          ),
        ),
      ),
    );
  }

  String _metricTitle(String id, bool ar) => switch (id) {
    'verification_pending' => ar ? 'طلبات تحقق معلقة' : 'Pending verification',
    'verification_decided' => ar ? 'طلبات محسومة' : 'Decisions in period',
    'verification_median_hours' =>
      ar ? 'متوسط زمن القرار (ساعات)' : 'Median decision time (hours)',
    'stock_active_pairs' => ar ? 'أزواج مخزون نشطة' : 'Active stock pairs',
    'disputes_active' => ar ? 'بلاغات نشطة' : 'Active disputes',
    'disputes_rate' => ar ? 'معدل البلاغات' : 'Dispute rate',
    'disputes_pair_coverage' =>
      ar ? 'تغطية أزواج البلاغات' : 'Dispute pair coverage',
    'disputes_by_reason' => ar ? 'البلاغات حسب السبب' : 'Disputes by reason',
    'alerts_created' => ar ? 'تنبيهات مرسلة' : 'Alerts created',
    'alerts_seen' => ar ? 'تنبيهات تمت مشاهدتها' : 'Alerts seen',
    'alerts_push_coverage' =>
      ar ? 'تغطية إشعارات الدفع' : 'Push coverage (approx.)',
    'catalogue_latest_build' => ar ? 'إصدار الكتالوج' : 'Catalogue build',
    'curation_bundle_version' => ar ? 'إصدار حزمة المراجعة' : 'Curation bundle',
    'curation_release_checksums' =>
      ar ? 'تغطية بصمات الإصدارات' : 'Release checksum coverage',
    'curation_pending_proposals' =>
      ar ? 'مقترحات مراجعة معلقة' : 'Pending curation',
    'portal_actions' => ar ? 'نشاط البوابة' : 'Portal activity',
    _ => id,
  };
}

class _CoverageRow extends StatelessWidget {
  const _CoverageRow({required this.row});
  final Map<String, dynamic> row;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(row['source'] as String? ?? ''),
      subtitle: Text(row['note'] as String? ?? ''),
      trailing: Text('${row['coverage_pct'] ?? '—'}%'),
      leading: Text(
        '${row['eligible_count'] ?? '—'}/${row['row_count'] ?? '—'}',
      ),
    ),
  );
}

class _PharmacyRow extends StatelessWidget {
  const _PharmacyRow({required this.row, required this.ar});
  final Map<String, dynamic> row;
  final bool ar;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(row['name'] as String? ?? ''),
      subtitle: Text(
        '${ar ? 'تحديثات المخزون' : 'Active pairs'}: ${row['active_pairs'] ?? 0} · ${ar ? 'الساعات مكتملة' : 'Hours complete'}: ${row['hours_complete'] == true ? (ar ? 'نعم' : 'Yes') : (ar ? 'لا' : 'No')}',
      ),
      trailing: Icon(
        row['is_verified'] == true ? Icons.verified : Icons.pending_outlined,
      ),
    ),
  );
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(message),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context).directoryRetry),
            ),
        ],
      ),
    ),
  );
}
