import 'package:flutter/material.dart';

import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import 'portal_directory_client.dart';

class PortalDirectoryPage extends StatefulWidget {
  const PortalDirectoryPage({required this.client, super.key});

  final PortalDirectoryClient? client;

  @override
  State<PortalDirectoryPage> createState() => _PortalDirectoryPageState();
}

class _PortalDirectoryPageState extends State<PortalDirectoryPage> {
  final TextEditingController _searchController = TextEditingController();
  List<PortalPharmacy> _pharmacies = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  static const int _pageSize = 100;
  String? _error;
  String _query = '';
  final Set<String> _saving = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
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
      final pharmacies = await client.listPharmacies(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _pharmacies = pharmacies;
        _hasMore = pharmacies.length == _pageSize;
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
      final next = await client.listPharmacies(
        limit: _pageSize,
        offset: _pharmacies.length,
      );
      if (!mounted) return;
      setState(() {
        _pharmacies = [..._pharmacies, ...next];
        _hasMore = next.length == _pageSize;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).directoryLoadError),
        ),
      );
    }
  }

  Future<void> _changeVerification(PortalPharmacy pharmacy) async {
    final l10n = AppLocalizations.of(context);
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          pharmacy.isVerified
              ? l10n.directoryUnverifyTitle
              : l10n.directoryVerifyTitle,
        ),
        content: TextField(
          key: const Key('directoryReason'),
          controller: reasonController,
          autofocus: true,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: l10n.directoryReasonLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.portalCancel),
          ),
          FilledButton(
            key: const Key('directoryConfirmVerification'),
            onPressed: () {
              final value = reasonController.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: Text(l10n.portalConfirm),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || reason.trim().isEmpty || widget.client == null) {
      return;
    }

    setState(() => _saving.add(pharmacy.id));
    try {
      await widget.client!.setPharmacyVerified(
        pharmacyId: pharmacy.id,
        verified: !pharmacy.isVerified,
        reason: reason.trim(),
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.directorySaveError)));
    } finally {
      if (mounted) setState(() => _saving.remove(pharmacy.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final filtered = _pharmacies
        .where((pharmacy) {
          final query = _query.trim().toLowerCase();
          if (query.isEmpty) return true;
          return <String?>[
            pharmacy.name,
            pharmacy.nameAr,
            pharmacy.address,
            pharmacy.addressAr,
            pharmacy.id,
          ].whereType<String>().any(
            (value) => value.toLowerCase().contains(query),
          );
        })
        .toList(growable: false);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        key: const Key('portalDirectoryPage'),
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.portalNavDirectory,
                  key: const Key('portalPageTitle'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: PortalColors.ink,
                  ),
                ),
              ),
              IconButton(
                key: const Key('directoryRefresh'),
                tooltip: l10n.directoryRefresh,
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('directorySearch'),
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.directorySearchHint,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          if (_error != null)
            _DirectoryMessage(
              icon: Icons.error_outline,
              message: _error == 'unavailable'
                  ? l10n.directoryUnavailable
                  : l10n.directoryLoadError,
              actionLabel: _error == 'unavailable' ? null : l10n.directoryRetry,
              onAction: _error == 'unavailable' ? null : _load,
            )
          else if (_loading && _pharmacies.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filtered.isEmpty)
            _DirectoryMessage(
              icon: Icons.local_pharmacy_outlined,
              message: l10n.directoryEmpty,
            )
          else ...[
            Text(
              '${filtered.length} ${l10n.directoryResults}',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: PortalColors.muted),
            ),
            const SizedBox(height: 10),
            for (final pharmacy in filtered)
              _PharmacyCard(
                pharmacy: pharmacy,
                isArabic: isArabic,
                saving: _saving.contains(pharmacy.id),
                onToggle: () => _changeVerification(pharmacy),
              ),
            if (_hasMore)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: OutlinedButton(
                    key: const Key('directoryLoadMore'),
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

class _PharmacyCard extends StatelessWidget {
  const _PharmacyCard({
    required this.pharmacy,
    required this.isArabic,
    required this.saving,
    required this.onToggle,
  });

  final PortalPharmacy pharmacy;
  final bool isArabic;
  final bool saving;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = isArabic && (pharmacy.nameAr?.isNotEmpty ?? false)
        ? pharmacy.nameAr!
        : pharmacy.name;
    final address = isArabic && (pharmacy.addressAr?.isNotEmpty ?? false)
        ? pharmacy.addressAr
        : pharmacy.address;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 300,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    '${pharmacy.id} · ${address ?? l10n.directoryNoAddress}',
                  ),
                  if (pharmacy.phoneMasked?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 4),
                    Text(
                      pharmacy.phoneMasked!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
                if (pharmacy.isMock)
                  Chip(
                    label: Text(l10n.directorySampleData),
                    visualDensity: VisualDensity.compact,
                  ),
                Chip(
                  avatar: Icon(
                    pharmacy.isVerified
                        ? Icons.verified
                        : Icons.pending_outlined,
                    size: 18,
                    color: pharmacy.isVerified
                        ? PortalColors.statusInText
                        : PortalColors.statusLowText,
                  ),
                  label: Text(
                    pharmacy.isVerified
                        ? l10n.directoryVerified
                        : l10n.directoryPending,
                  ),
                ),
                OutlinedButton(
                  onPressed: saving ? null : onToggle,
                  child: saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          pharmacy.isVerified
                              ? l10n.directoryUnverify
                              : l10n.directoryVerify,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectoryMessage extends StatelessWidget {
  const _DirectoryMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(icon, color: PortalColors.muted, size: 32),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}
