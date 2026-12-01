import 'package:flutter/material.dart';

import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import 'portal_catalogue_client.dart';

class PortalCataloguePage extends StatefulWidget {
  const PortalCataloguePage({required this.client, super.key});

  final PortalCatalogueClient? client;

  @override
  State<PortalCataloguePage> createState() => _PortalCataloguePageState();
}

class _PortalCataloguePageState extends State<PortalCataloguePage> {
  static const _pageSize = 50;
  List<PortalCatalogueBuild> _builds = const [];
  List<PortalCatalogueMetric> _metrics = const [];
  List<PortalCatalogueIssue> _issues = const [];
  String? _buildId;
  String? _status;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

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
    try {
      final builds = await client.listBuilds();
      final selectedId = builds.any((build) => build.id == _buildId)
          ? _buildId
          : (builds.isEmpty ? null : builds.first.id);
      final results = await Future.wait([
        if (selectedId != null) client.listQualityMetrics(selectedId),
        client.listIssues(status: _status, limit: _pageSize),
      ]);
      if (!mounted) return;
      setState(() {
        _builds = builds;
        _buildId = selectedId;
        _metrics = selectedId == null
            ? const []
            : results.first as List<PortalCatalogueMetric>;
        _issues = results.last as List<PortalCatalogueIssue>;
        _hasMore = _issues.length == _pageSize;
        _loadingMore = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'load';
      });
    }
  }

  Future<void> _loadMore() async {
    final client = widget.client;
    if (client == null || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final next = await client.listIssues(
        status: _status,
        limit: _pageSize,
        offset: _issues.length,
      );
      if (!mounted) return;
      setState(() {
        _issues = [..._issues, ...next];
        _hasMore = next.length == _pageSize;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).catalogueLoadError),
        ),
      );
    }
  }

  Future<void> _createIssue() async {
    final l10n = AppLocalizations.of(context);
    final buildId = _buildId;
    if (widget.client == null || buildId == null) return;
    final medicine = TextEditingController();
    final type = TextEditingController();
    final note = TextEditingController();
    String severity = 'moderate';
    final result = await showDialog<(String, String, String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.catalogueNewIssue),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('catalogueMedicineId'),
                  controller: medicine,
                  decoration: InputDecoration(
                    labelText: l10n.catalogueMedicineId,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('catalogueIssueType'),
                  controller: type,
                  decoration: InputDecoration(
                    labelText: l10n.catalogueIssueType,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: severity,
                  decoration: InputDecoration(
                    labelText: l10n.catalogueSeverity,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'minor',
                      child: Text(l10n.catalogueMinor),
                    ),
                    DropdownMenuItem(
                      value: 'moderate',
                      child: Text(l10n.catalogueModerate),
                    ),
                    DropdownMenuItem(
                      value: 'major',
                      child: Text(l10n.catalogueMajor),
                    ),
                  ],
                  onChanged: (value) => setDialogState(() {
                    if (value != null) severity = value;
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('catalogueIssueNote'),
                  controller: note,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: l10n.catalogueNoteOptional,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.portalCancel),
            ),
            FilledButton(
              key: const Key('catalogueCreateIssue'),
              onPressed: () {
                if (medicine.text.trim().isEmpty || type.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(context, (
                  medicine.text.trim(),
                  type.text.trim(),
                  severity,
                  note.text.trim(),
                ));
              },
              child: Text(l10n.portalConfirm),
            ),
          ],
        ),
      ),
    );
    medicine.dispose();
    type.dispose();
    note.dispose();
    if (result == null || widget.client == null) return;
    try {
      await widget.client!.createIssue(
        buildId: buildId,
        medicineId: result.$1,
        issueType: result.$2,
        severity: result.$3,
        note: result.$4,
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.catalogueSaveError)));
    }
  }

  Future<void> _setIssueStatus(
    PortalCatalogueIssue issue,
    String status,
  ) async {
    final client = widget.client;
    if (client == null) return;
    try {
      await client.updateIssue(
        issue: issue,
        status: status,
        resolvedInBuildId: status == 'resolved' ? _buildId : null,
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).catalogueSaveError),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    PortalCatalogueBuild? selectedBuild;
    for (final build in _builds) {
      if (build.id == _buildId) selectedBuild = build;
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        key: const Key('portalCataloguePage'),
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.portalNavCatalogue,
                  key: const Key('portalPageTitle'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: PortalColors.ink,
                  ),
                ),
              ),
              IconButton(
                key: const Key('catalogueRefresh'),
                tooltip: l10n.directoryRefresh,
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_error != null)
            _CatalogueMessage(
              message: _error == 'unavailable'
                  ? l10n.catalogueUnavailable
                  : l10n.catalogueLoadError,
              retry: _error == 'unavailable' ? null : _load,
            )
          else if (_loading && _builds.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            if (_builds.isEmpty)
              _CatalogueMessage(message: l10n.catalogueNoBuilds),
            if (_builds.isNotEmpty)
              DropdownButtonFormField<String>(
                key: const Key('catalogueBuild'),
                value: _buildId,
                decoration: InputDecoration(
                  labelText: l10n.catalogueBuild,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final build in _builds)
                    DropdownMenuItem(
                      value: build.id,
                      child: Text('${l10n.catalogueVersion} ${build.version}'),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _buildId = value);
                  _load();
                },
              ),
            if (selectedBuild != null) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 18,
                    runSpacing: 8,
                    children: [
                      _BuildDatum(
                        label: l10n.catalogueRows,
                        value: '${selectedBuild.rowCount ?? '—'}',
                      ),
                      _BuildDatum(
                        label: l10n.catalogueSchema,
                        value: '${selectedBuild.schemaVersion}',
                      ),
                      _BuildDatum(
                        label: l10n.catalogueSource,
                        value: selectedBuild.sourceDataset ?? '—',
                      ),
                      _BuildDatum(
                        label: l10n.catalogueLicense,
                        value: selectedBuild.sourceLicense ?? '—',
                      ),
                      _BuildDatum(
                        label: l10n.catalogueChecksum,
                        value: selectedBuild.checksum ?? '—',
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              l10n.catalogueQualityMetrics,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (_metrics.isEmpty)
              _CatalogueMessage(message: l10n.catalogueNoMetrics)
            else
              for (final metric in _metrics)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(metric.key),
                    subtitle: Text(
                      [
                        if (metric.denominator != null)
                          '${l10n.catalogueDenominator}: ${metric.denominator}',
                        if (metric.note?.isNotEmpty ?? false) metric.note!,
                      ].join(' · '),
                    ),
                    trailing: Text(
                      metric.measured
                          ? '${metric.value ?? '—'}${metric.share == null ? '' : ' · ${(metric.share! * 100).toStringAsFixed(1)}%'}'
                          : l10n.catalogueNotMeasured,
                    ),
                  ),
                ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.catalogueIssueQueue,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                FilledButton.icon(
                  key: const Key('catalogueNewIssueButton'),
                  onPressed: _buildId == null ? null : _createIssue,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.catalogueNewIssue),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              key: const Key('catalogueIssueStatus'),
              value: _status,
              decoration: InputDecoration(
                labelText: l10n.catalogueFilterStatus,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(l10n.catalogueAllStatuses),
                ),
                DropdownMenuItem(
                  value: 'open',
                  child: Text(l10n.catalogueOpen),
                ),
                DropdownMenuItem(
                  value: 'triaged',
                  child: Text(l10n.catalogueTriaged),
                ),
                DropdownMenuItem(
                  value: 'resolved',
                  child: Text(l10n.catalogueResolved),
                ),
                DropdownMenuItem(
                  value: 'wont_fix',
                  child: Text(l10n.catalogueWontFix),
                ),
              ],
              onChanged: (value) {
                setState(() => _status = value);
                _load();
              },
            ),
            const SizedBox(height: 10),
            if (_issues.isEmpty)
              _CatalogueMessage(message: l10n.catalogueNoIssues)
            else
              for (final issue in _issues)
                _IssueCard(
                  issue: issue,
                  onTriage: () => _setIssueStatus(issue, 'triaged'),
                  onResolve: () => _setIssueStatus(issue, 'resolved'),
                  onWontFix: () => _setIssueStatus(issue, 'wont_fix'),
                ),
            if (_hasMore)
              Center(
                child: OutlinedButton(
                  key: const Key('catalogueLoadMore'),
                  onPressed: _loadingMore ? null : _loadMore,
                  child: Text(l10n.directoryLoadMore),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _BuildDatum extends StatelessWidget {
  const _BuildDatum({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 180,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        SelectableText(value, maxLines: 2),
      ],
    ),
  );
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({
    required this.issue,
    required this.onTriage,
    required this.onResolve,
    required this.onWontFix,
  });
  final PortalCatalogueIssue issue;
  final VoidCallback onTriage;
  final VoidCallback onResolve;
  final VoidCallback onWontFix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(label: Text(_severityLabel(l10n, issue.severity))),
                Chip(label: Text(_statusLabel(l10n, issue.status))),
                Text(
                  '${issue.issueType} · ${issue.medicineId ?? l10n.catalogueNoMedicineId}',
                ),
              ],
            ),
            if (issue.note?.isNotEmpty ?? false) Text(issue.note!),
            if (issue.assignedToName?.isNotEmpty ?? false)
              Text('${l10n.catalogueAssignedTo}: ${issue.assignedToName}'),
            if (issue.status == 'open' || issue.status == 'triaged') ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  if (issue.status == 'open')
                    OutlinedButton(
                      onPressed: onTriage,
                      child: Text(l10n.catalogueMarkTriaged),
                    ),
                  OutlinedButton(
                    onPressed: onResolve,
                    child: Text(l10n.catalogueResolve),
                  ),
                  OutlinedButton(
                    onPressed: onWontFix,
                    child: Text(l10n.catalogueWontFix),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _severityLabel(AppLocalizations l10n, String severity) =>
      switch (severity) {
        'minor' => l10n.catalogueMinor,
        'moderate' => l10n.catalogueModerate,
        _ => l10n.catalogueMajor,
      };

  String _statusLabel(AppLocalizations l10n, String status) => switch (status) {
    'open' => l10n.catalogueOpen,
    'triaged' => l10n.catalogueTriaged,
    'resolved' => l10n.catalogueResolved,
    'wont_fix' => l10n.catalogueWontFix,
    _ => status,
  };
}

class _CatalogueMessage extends StatelessWidget {
  const _CatalogueMessage({required this.message, this.retry});
  final String message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          if (retry != null)
            TextButton(
              onPressed: retry,
              child: Text(AppLocalizations.of(context).directoryRetry),
            ),
        ],
      ),
    ),
  );
}
