import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import 'portal_exports_client.dart';

class PortalExportsPage extends StatefulWidget {
  const PortalExportsPage({required this.client, super.key});
  final PortalExportsClient? client;
  @override
  State<PortalExportsPage> createState() => _PortalExportsPageState();
}

class _PortalExportsPageState extends State<PortalExportsPage> {
  List<PortalExportJob> _jobs = const [];
  String _kind = 'dashboard_csv';
  bool _loading = true;
  bool _busy = false;
  bool _canAudit = false;
  bool _canRequest = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = widget.client;
    if (client == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        client.listJobs(),
        client.canRequest(),
        client.canExportAudit(),
      ]);
      if (!mounted) return;
      setState(() => _jobs = results[0] as List<PortalExportJob>);
      setState(() => _canRequest = results[1] as bool);
      setState(() => _canAudit = results[2] as bool);
      setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = 'load');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _mutate(Future<void> Function() action) async {
    final client = widget.client;
    if (client == null || _busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } catch (_) {
      if (mounted) setState(() => _error = 'action');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(PortalExportJob job) async {
    try {
      final url = await widget.client!.download(job.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            _ar(context) ? 'رابط تنزيل مؤقت' : 'Temporary download link',
          ),
          content: SelectableText(url),
          actions: [
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: url)),
              child: Text(_ar(context) ? 'نسخ الرابط' : 'Copy link'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_ar(context) ? 'إغلاق' : 'Close'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'download');
    }
  }

  bool _ar(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';
  String _kindLabel(String kind, bool ar) => switch (kind) {
    'directory_csv' => ar ? 'دليل الصيدليات (CSV)' : 'Pharmacy directory (CSV)',
    'catalogue_quality_csv' =>
      ar ? 'جودة الكتالوج (CSV)' : 'Catalogue quality (CSV)',
    'curation_bundle_json' =>
      ar ? 'حزمة المراجعة (JSON)' : 'Curation bundle (JSON)',
    'dashboard_csv' => ar ? 'لوحة المؤشرات (CSV)' : 'Dashboard (CSV)',
    'audit_csv' => ar ? 'سجل التدقيق (CSV)' : 'Audit log (CSV)',
    _ => kind,
  };
  String _statusLabel(String status, bool ar) => switch (status) {
    'queued' => ar ? 'في قائمة الانتظار' : 'Queued',
    'running' => ar ? 'قيد التنفيذ' : 'Running',
    'ready' => ar ? 'جاهز' : 'Ready',
    'failed' => ar ? 'فشل' : 'Failed',
    'expired' => ar ? 'منتهي' : 'Expired',
    'cancelled' => ar ? 'ملغي' : 'Cancelled',
    _ => status,
  };

  @override
  Widget build(BuildContext context) {
    final ar = _ar(context);
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            ar ? 'التصدير' : 'Exports',
            key: const Key('portalPageTitle'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          if (widget.client == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(l10n.portalPreviewBanner),
              ),
            )
          else ...[
            if (_canRequest)
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      key: const Key('exportKind'),
                      value: _kind,
                      items: [
                        for (final kind in [
                          'directory_csv',
                          'catalogue_quality_csv',
                          'curation_bundle_json',
                          'dashboard_csv',
                          if (_canAudit) 'audit_csv',
                        ])
                          DropdownMenuItem(
                            value: kind,
                            child: Text(_kindLabel(kind, ar)),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _kind = value ?? _kind),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('requestExport'),
                    onPressed: _busy
                        ? null
                        : () => _mutate(() => widget.client!.request(_kind)),
                    child: Text(ar ? 'إنشاء تصدير' : 'Request export'),
                  ),
                ],
              ),
            if (_error != null)
              Card(
                child: ListTile(
                  title: Text(
                    _error == 'download'
                        ? (ar
                              ? 'تعذر إنشاء رابط التنزيل. قد لا تكون خدمة التنزيل منشورة بعد.'
                              : 'Could not create a download link. The download service may not be deployed yet.')
                        : _error == 'action'
                        ? (ar
                              ? 'تعذر تنفيذ الطلب. تحقق من صلاحيتك.'
                              : 'Request failed. Check your access.')
                        : (ar
                              ? 'تعذر تحميل سجل التصدير.'
                              : 'Could not load export history.'),
                    subtitle: TextButton(
                      onPressed: _load,
                      child: Text(l10n.directoryRetry),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              ar ? 'سجل طلبات التصدير' : 'Export history',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_jobs.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    ar ? 'لا توجد طلبات تصدير' : 'No export jobs yet',
                  ),
                ),
              )
            else
              for (final job in _jobs)
                Card(
                  child: ListTile(
                    title: Text(_kindLabel(job.kind, ar)),
                    subtitle: Text(
                      '${_statusLabel(job.status, ar)} · ${job.createdAt?.toLocal().toString().split('.').first ?? ''}${job.rowCount == null ? '' : ' · ${job.rowCount} ${ar ? 'صف' : 'rows'}'}${job.errorCode == null ? '' : ' · ${job.errorCode}'}',
                    ),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        if (job.status == 'queued' || job.status == 'running')
                          IconButton(
                            tooltip: ar ? 'إلغاء' : 'Cancel',
                            onPressed: _busy
                                ? null
                                : () => _mutate(
                                    () => widget.client!.cancel(job.id),
                                  ),
                            icon: const Icon(Icons.cancel_outlined),
                          ),
                        if (job.status == 'ready')
                          IconButton(
                            tooltip: ar ? 'تنزيل' : 'Download',
                            onPressed: _busy ? null : () => _download(job),
                            icon: const Icon(Icons.download),
                          ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 10),
            Text(
              ar
                  ? 'الملفات خاصة، وروابط التنزيل مؤقتة.'
                  : 'Files are private and download links expire.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
      onRefresh: _load,
    );
  }
}
