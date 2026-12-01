import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import 'portal_curation_client.dart';

class PortalCurationPage extends StatefulWidget {
  const PortalCurationPage({
    required this.client,
    this.initialKind = 'rx_status',
    super.key,
  });

  final PortalCurationClient? client;
  final String initialKind;

  @override
  State<PortalCurationPage> createState() => _PortalCurationPageState();
}

class _PortalCurationPageState extends State<PortalCurationPage> {
  String _kind = 'rx_status';
  String? _selectedId;
  Map<String, dynamic>? _currentRelease;
  List<PortalCurationProposal> _proposals = const [];
  PortalCurationProposalDetail? _detail;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    _load();
  }

  @override
  void didUpdateWidget(covariant PortalCurationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialKind != widget.initialKind) {
      _kind = widget.initialKind;
      _selectedId = null;
      _load();
    }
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
      final release = await client.currentRelease();
      final proposals = await client.listProposals(kind: _kind);
      final selected = proposals.any((proposal) => proposal.id == _selectedId)
          ? _selectedId
          : (proposals.isEmpty ? null : proposals.first.id);
      final detail = selected == null
          ? null
          : await client.proposalDiff(selected);
      if (!mounted) return;
      setState(() {
        _currentRelease = release;
        _proposals = proposals;
        _selectedId = selected;
        _detail = detail;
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

  Future<void> _select(PortalCurationProposal proposal) async {
    final client = widget.client;
    if (client == null) return;
    setState(() {
      _selectedId = proposal.id;
      _detail = null;
      _busy = true;
      _error = null;
    });
    try {
      final detail = await client.proposalDiff(proposal.id);
      if (!mounted) return;
      setState(() => _detail = detail);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'detail');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createProposal() async {
    final client = widget.client;
    if (client == null) return;
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final rationaleController = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.curationNewProposal),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('curationProposalTitle'),
                controller: titleController,
                maxLength: 160,
                decoration: InputDecoration(
                  labelText: l10n.curationTitle,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('curationProposalRationale'),
                controller: rationaleController,
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: l10n.curationRationale,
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
            key: const Key('curationCreateProposal'),
            onPressed: () {
              final title = titleController.text.trim();
              final rationale = rationaleController.text.trim();
              if (title.length < 3 || rationale.length < 3) return;
              Navigator.pop(context, (title, rationale));
            },
            child: Text(l10n.portalConfirm),
          ),
        ],
      ),
    );
    titleController.dispose();
    rationaleController.dispose();
    if (result == null) return;
    setState(() => _busy = true);
    try {
      final releaseId = _currentRelease?['id'] as String?;
      final id = await client.createProposal(
        kind: _kind,
        title: result.$1,
        rationale: result.$2,
        baseReleaseId: releaseId,
      );
      _selectedId = id;
      await _load();
    } catch (_) {
      if (!mounted) return;
      _showError(l10n.curationSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addItem() async {
    final client = widget.client;
    final detail = _detail;
    final proposalId = _selectedId;
    if (client == null || detail == null || proposalId == null) return;
    final l10n = AppLocalizations.of(context);
    final keyController = TextEditingController();
    final valueController = TextEditingController(
      text: _kind == 'rx_status'
          ? '{"status":"prescription_only"}'
          : (_kind == 'equivalence' ? '{"brand":""}' : '{}'),
    );
    final rationaleController = TextEditingController();
    final sourceController = TextEditingController();
    var itemType = _kind == 'rx_status' ? 'rx_set' : 'equivalence_exclude';
    final result =
        await showDialog<
          (String, String, Map<String, dynamic>, String, String?)
        >(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(l10n.curationAddItem),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: itemType,
                        decoration: InputDecoration(
                          labelText: l10n.curationItemType,
                          border: const OutlineInputBorder(),
                        ),
                        items: _kind == 'rx_status'
                            ? [
                                DropdownMenuItem(
                                  value: 'rx_set',
                                  child: Text(l10n.curationRxSet),
                                ),
                              ]
                            : [
                                DropdownMenuItem(
                                  value: 'equivalence_exclude',
                                  child: Text(l10n.curationExclude),
                                ),
                                DropdownMenuItem(
                                  value: 'equivalence_prefer',
                                  child: Text(l10n.curationPrefer),
                                ),
                              ],
                        onChanged: (value) {
                          if (value != null)
                            setDialogState(() => itemType = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('curationMatchKey'),
                        controller: keyController,
                        decoration: InputDecoration(
                          labelText: l10n.curationMatchKey,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('curationItemValue'),
                        controller: valueController,
                        minLines: 2,
                        maxLines: 5,
                        decoration: InputDecoration(
                          labelText: l10n.curationValueJson,
                          helperText: _kind == 'rx_status'
                              ? '{"status":"otc"} or {"status":"prescription_only"}'
                              : '{"brand":"Brand name"}',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('curationItemRationale'),
                        controller: rationaleController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: l10n.curationRationale,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('curationSourceUrl'),
                        controller: sourceController,
                        decoration: InputDecoration(
                          labelText: l10n.curationSourceUrl,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.portalCancel),
                ),
                FilledButton(
                  key: const Key('curationSaveItem'),
                  onPressed: () {
                    try {
                      final decoded = jsonDecode(valueController.text.trim());
                      if (keyController.text.trim().isEmpty ||
                          decoded is! Map<String, dynamic>) {
                        return;
                      }
                      final needsSource =
                          itemType == 'rx_set' ||
                          itemType == 'equivalence_prefer';
                      final source = sourceController.text.trim();
                      if (needsSource && source.isEmpty) return;
                      Navigator.pop(context, (
                        itemType,
                        keyController.text.trim(),
                        decoded,
                        rationaleController.text.trim(),
                        source.isEmpty ? null : source,
                      ));
                    } on FormatException {
                      return;
                    }
                  },
                  child: Text(l10n.portalConfirm),
                ),
              ],
            ),
          ),
        );
    keyController.dispose();
    valueController.dispose();
    rationaleController.dispose();
    sourceController.dispose();
    if (result == null) return;
    await _perform(
      () => client.upsertItem(
        proposalId: proposalId,
        itemType: result.$1,
        matchKey: result.$2,
        value: result.$3,
        rationale: result.$4,
        sourceUrl: result.$5,
      ),
    );
  }

  Future<void> _deleteItem(String itemId) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.curationDeleteItemTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.portalCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.portalConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true && widget.client != null) {
      await _perform(() => widget.client!.deleteItem(itemId));
    }
  }

  Future<void> _submit() async {
    final id = _selectedId;
    if (id != null && widget.client != null) {
      await _perform(() => widget.client!.submit(id));
    }
  }

  Future<void> _withdraw() async {
    final id = _selectedId;
    if (id == null || widget.client == null) return;
    final l10n = AppLocalizations.of(context);
    final note = await _noteDialog(l10n.curationWithdrawTitle, required: false);
    if (note != null) {
      await _perform(() => widget.client!.withdraw(id, note));
    }
  }

  Future<void> _review(String decision) async {
    final id = _selectedId;
    if (id == null || widget.client == null) return;
    final l10n = AppLocalizations.of(context);
    final note = await _noteDialog(
      decision == 'approve'
          ? l10n.curationApproveTitle
          : l10n.curationRejectTitle,
      required: decision == 'reject',
    );
    if (note != null) {
      await _perform(() => widget.client!.review(id, decision, note));
    }
  }

  Future<void> _publish() async {
    final id = _selectedId;
    if (id == null || widget.client == null) return;
    final l10n = AppLocalizations.of(context);
    final notes = await _noteDialog(l10n.curationPublishTitle, required: false);
    if (notes != null) {
      await _perform(() => widget.client!.publish(id, notes));
    }
  }

  Future<String?> _noteDialog(String title, {required bool required}) async {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context);
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: const Key('curationReviewNote'),
          controller: controller,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: required
                ? l10n.curationReviewNoteRequired
                : l10n.curationReviewNoteOptional,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.portalCancel),
          ),
          FilledButton(
            key: const Key('curationConfirmNote'),
            onPressed: () {
              final value = controller.text.trim();
              if (required && value.isEmpty) return;
              Navigator.pop(context, value);
            },
            child: Text(l10n.portalConfirm),
          ),
        ],
      ),
    );
    controller.dispose();
    return note;
  }

  Future<void> _perform(Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      await _load();
    } catch (_) {
      if (mounted) _showError(l10n.curationSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final proposal = _detail?.proposal;
    final status = proposal?['status'] as String?;
    final isDraft = status == 'draft';
    final canReview = status == 'submitted';
    final canPublish = status == 'approved';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        key: const Key('portalCurationPage'),
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            l10n.portalNavRxStatus,
            key: const Key('portalPageTitle'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: PortalColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            key: const Key('curationKind'),
            segments: [
              ButtonSegment(
                value: 'rx_status',
                label: Text(l10n.curationRxStatus),
              ),
              ButtonSegment(
                value: 'equivalence',
                label: Text(l10n.curationEquivalence),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (selected) {
              setState(() {
                _kind = selected.first;
                _selectedId = null;
              });
              _load();
            },
          ),
          const SizedBox(height: 12),
          if (_error != null)
            _CurationMessage(
              message: _error == 'unavailable'
                  ? l10n.curationUnavailable
                  : _error == 'detail'
                  ? l10n.curationDetailError
                  : l10n.curationLoadError,
              onRetry: _error == 'unavailable' ? null : _load,
            )
          else if (_loading && _proposals.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.curationProposals,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                FilledButton.icon(
                  key: const Key('curationNewProposalButton'),
                  onPressed: _busy ? null : _createProposal,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.curationNewProposal),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_proposals.isEmpty)
              _CurationMessage(message: l10n.curationNoProposals)
            else
              for (final item in _proposals)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    key: Key('curationProposal_${item.id}'),
                    selected: item.id == _selectedId,
                    title: Text(item.title),
                    subtitle: Text(
                      [
                        _statusLabel(l10n, item.status),
                        if (item.proposedByName?.isNotEmpty ?? false)
                          '${l10n.curationProposedBy}: ${item.proposedByName}',
                        if (item.bundleVersion != null)
                          '${l10n.curationBundleVersion}: ${item.bundleVersion}',
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy ? null : () => _select(item),
                  ),
                ),
            if (_selectedId != null && _busy && _detail == null)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_detail != null) ...[
              const SizedBox(height: 12),
              _buildDetail(l10n, _detail!, isDraft, canReview, canPublish),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildDetail(
    AppLocalizations l10n,
    PortalCurationProposalDetail detail,
    bool isDraft,
    bool canReview,
    bool canPublish,
  ) {
    final theme = Theme.of(context);
    final proposal = detail.proposal;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              proposal['title'] as String? ?? '',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(_statusLabel(l10n, proposal['status'] as String? ?? 'draft')),
            if (detail.staleBase)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _CurationMessage(message: l10n.curationStaleBase),
              ),
            if (detail.validation['ok'] == false)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _CurationMessage(message: l10n.curationPayloadInvalid),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.curationItems} (${detail.items.length})',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (isDraft)
                  OutlinedButton.icon(
                    key: const Key('curationAddItemButton'),
                    onPressed: _busy ? null : _addItem,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.curationAddItem),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (detail.items.isEmpty)
              Text(l10n.curationNoItems)
            else
              for (final item in detail.items)
                Card(
                  color: PortalColors.background,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('${item['item_type']} · ${item['match_key']}'),
                    subtitle: Text(
                      [
                        jsonEncode(item['value']),
                        if (item['rationale'] != null) '${item['rationale']}',
                        if (item['source_url'] != null) '${item['source_url']}',
                      ].join('\n'),
                    ),
                    trailing: isDraft
                        ? IconButton(
                            tooltip: l10n.curationDeleteItem,
                            onPressed: _busy
                                ? null
                                : () => _deleteItem(item['id'] as String),
                            icon: const Icon(Icons.delete_outline),
                          )
                        : null,
                  ),
                ),
            const SizedBox(height: 12),
            Text(
              l10n.curationProposedBundle,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            SelectableText(
              const JsonEncoder.withIndent('  ')
                  .convert(detail.proposedPayload),
              key: const Key('curationProposedPayload'),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (isDraft && detail.items.isNotEmpty)
                  FilledButton(
                    key: const Key('curationSubmitProposal'),
                    onPressed: _busy ? null : _submit,
                    child: Text(l10n.curationSubmit),
                  ),
                if (isDraft || proposal['status'] == 'submitted')
                  OutlinedButton(
                    onPressed: _busy ? null : _withdraw,
                    child: Text(l10n.curationWithdraw),
                  ),
                if (canReview) ...[
                  OutlinedButton(
                    onPressed: _busy ? null : () => _review('reject'),
                    child: Text(l10n.approvalReject),
                  ),
                  FilledButton(
                    onPressed: _busy ? null : () => _review('approve'),
                    child: Text(l10n.curationReviewApprove),
                  ),
                ],
                if (canPublish)
                  FilledButton.icon(
                    key: const Key('curationPublishProposal'),
                    onPressed: _busy ? null : _publish,
                    icon: const Icon(Icons.publish),
                    label: Text(l10n.curationPublish),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n, String status) => switch (status) {
    'draft' => l10n.curationDraft,
    'submitted' => l10n.curationSubmitted,
    'approved' => l10n.curationApproved,
    'rejected' => l10n.curationRejected,
    'published' => l10n.curationPublished,
    'withdrawn' => l10n.curationWithdrawn,
    _ => status,
  };
}

class _CurationMessage extends StatelessWidget {
  const _CurationMessage({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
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
