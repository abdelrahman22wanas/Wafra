import 'package:flutter/material.dart';

import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import 'portal_approvals_client.dart';

class PortalApprovalsPage extends StatefulWidget {
  const PortalApprovalsPage({required this.client, super.key});

  final PortalApprovalsClient? client;

  @override
  State<PortalApprovalsPage> createState() => _PortalApprovalsPageState();
}

class _PortalApprovalsPageState extends State<PortalApprovalsPage> {
  final _search = TextEditingController();
  List<PortalApproval> _rows = const [];
  String _status = 'pending';
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  static const int _pageSize = 50;
  String? _error;
  final Set<String> _saving = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
      final rows = await client.listApprovals(
        status: _status,
        query: _search.text.trim().isEmpty ? null : _search.text.trim(),
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _hasMore = rows.length == _pageSize;
        _loadingMore = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'load';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final client = widget.client;
    if (client == null || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final rows = await client.listApprovals(
        status: _status,
        query: _search.text.trim().isEmpty ? null : _search.text.trim(),
        limit: _pageSize,
        offset: _rows.length,
      );
      if (!mounted) return;
      setState(() {
        _rows = [..._rows, ...rows];
        _hasMore = rows.length == _pageSize;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).approvalLoadError)),
      );
    }
  }

  Future<void> _review(PortalApproval row, String decision) async {
    final l10n = AppLocalizations.of(context);
    final noteController = TextEditingController();
    final pharmacyController = TextEditingController(
      text: row.pharmacyId ?? '',
    );
    final requiresNote = decision != 'approve';
    final result = await showDialog<(String, String?)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(switch (decision) {
          'approve' => l10n.approvalApproveTitle,
          'reject' => l10n.approvalRejectTitle,
          _ => l10n.approvalInfoTitle,
        }),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (decision == 'approve') ...[
                TextField(
                  key: const Key('approvalPharmacyId'),
                  controller: pharmacyController,
                  decoration: InputDecoration(
                    labelText: l10n.approvalPharmacyId,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                key: const Key('approvalReviewNote'),
                controller: noteController,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: requiresNote
                      ? l10n.approvalNoteRequired
                      : l10n.approvalNoteOptional,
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
            key: const Key('approvalConfirmReview'),
            onPressed: () {
              final pharmacyId = pharmacyController.text.trim();
              final note = noteController.text.trim();
              if ((requiresNote && note.isEmpty) ||
                  (decision == 'approve' && pharmacyId.isEmpty)) {
                return;
              }
              Navigator.pop(context, (note, pharmacyId));
            },
            child: Text(l10n.portalConfirm),
          ),
        ],
      ),
    );
    noteController.dispose();
    pharmacyController.dispose();
    if (result == null || widget.client == null) return;

    setState(() => _saving.add(row.profileId));
    try {
      await widget.client!.decide(
        profileId: row.profileId,
        decision: decision,
        pharmacyId: decision == 'approve' ? result.$2 : null,
        note: result.$1,
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.approvalSaveError)));
    } finally {
      if (mounted) setState(() => _saving.remove(row.profileId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        key: const Key('portalApprovalsPage'),
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            l10n.portalNavApprovals,
            key: const Key('portalPageTitle'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: PortalColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('approvalSearch'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.approvalSearchHint,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('approvalStatus'),
            value: _status,
            decoration: InputDecoration(
              labelText: l10n.approvalStatus,
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(
                value: 'pending',
                child: Text(l10n.approvalPending),
              ),
              DropdownMenuItem(
                value: 'needs_info',
                child: Text(l10n.approvalNeedsInfo),
              ),
              DropdownMenuItem(
                value: 'decided',
                child: Text(l10n.approvalDecided),
              ),
              DropdownMenuItem(value: 'all', child: Text(l10n.approvalAll)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _status = value);
              _load();
            },
          ),
          const SizedBox(height: 18),
          if (_error != null)
            _ApprovalMessage(
              message: _error == 'unavailable'
                  ? l10n.approvalUnavailable
                  : l10n.approvalLoadError,
              onRetry: _error == 'unavailable' ? null : _load,
            )
          else if (_loading && _rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_rows.isEmpty)
            _ApprovalMessage(message: l10n.approvalEmpty)
          else ...[
            for (final row in _rows)
              _ApprovalCard(
                row: row,
                saving: _saving.contains(row.profileId),
                onReview: (decision) => _review(row, decision),
              ),
            if (_hasMore)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: OutlinedButton(
                    key: const Key('approvalLoadMore'),
                    onPressed: _loadingMore ? null : _loadMore,
                    child: _loadingMore
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.directoryLoadMore),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({
    required this.row,
    required this.saving,
    required this.onReview,
  });

  final PortalApproval row;
  final bool saving;
  final ValueChanged<String> onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final submitted = row.submittedAt == null
        ? l10n.approvalUnknownDate
        : MaterialLocalizations.of(context)
              .formatMediumDate(row.submittedAt!.toLocal());
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  row.displayName ?? l10n.approvalUnknownPerson,
                  style: theme.textTheme.titleMedium,
                ),
                Chip(label: Text(_statusLabel(l10n, row.status))),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (row.phoneMasked?.isNotEmpty ?? false) row.phoneMasked!,
                if (row.pharmacyName?.isNotEmpty ?? false) row.pharmacyName!,
                submitted,
                if (row.source == 'legacy') l10n.approvalLegacyRequest,
              ].join(' · '),
            ),
            if (_canDecide(row.status)) ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: saving ? null : () => onReview('needs_info'),
                    child: Text(l10n.approvalRequestInfo),
                  ),
                  OutlinedButton(
                    onPressed: saving ? null : () => onReview('reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PortalColors.red,
                    ),
                    child: Text(l10n.approvalReject),
                  ),
                  FilledButton(
                    onPressed: saving ? null : () => onReview('approve'),
                    child: saving
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.approvalApprove),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _canDecide(String status) =>
      status == 'pending' || status == 'needs_info';

  String _statusLabel(AppLocalizations l10n, String status) => switch (status) {
    'pending' => l10n.approvalPending,
    'needs_info' => l10n.approvalNeedsInfo,
    'approved' => l10n.approvalApproved,
    'rejected' => l10n.approvalRejected,
    'withdrawn' => l10n.approvalWithdrawn,
    _ => l10n.approvalDecided,
  };
}

class _ApprovalMessage extends StatelessWidget {
  const _ApprovalMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context).directoryRetry),
            ),
          ],
        ],
      ),
    ),
  );
}
