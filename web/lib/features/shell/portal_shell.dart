import 'package:flutter/material.dart';

import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import '../directory/portal_directory_client.dart';
import '../directory/portal_directory_page.dart';
import '../approvals/portal_approvals_client.dart';
import '../approvals/portal_approvals_page.dart';
import '../catalogue/portal_catalogue_client.dart';
import '../catalogue/portal_catalogue_page.dart';
import '../curation/portal_curation_client.dart';
import '../curation/portal_curation_page.dart';
import '../dashboard/portal_dashboard_client.dart';
import '../dashboard/portal_dashboard_page.dart';
import '../exports/portal_exports_client.dart';
import '../exports/portal_exports_page.dart';

class PortalDestination {
  const PortalDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations l10n) label;
}

const List<PortalDestination> kPortalDestinations = <PortalDestination>[
  PortalDestination(
    icon: Icons.login_outlined,
    selectedIcon: Icons.login,
    label: _loginLabel,
  ),
  PortalDestination(
    icon: Icons.verified_user_outlined,
    selectedIcon: Icons.verified_user,
    label: _approvalsLabel,
  ),
  PortalDestination(
    icon: Icons.local_pharmacy_outlined,
    selectedIcon: Icons.local_pharmacy,
    label: _directoryLabel,
  ),
  PortalDestination(
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check,
    label: _catalogueLabel,
  ),
  PortalDestination(
    icon: Icons.medication_outlined,
    selectedIcon: Icons.medication,
    label: _rxLabel,
  ),
  PortalDestination(
    icon: Icons.compare_arrows_outlined,
    selectedIcon: Icons.compare_arrows,
    label: _equivalenceLabel,
  ),
  PortalDestination(
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights,
    label: _dashboardLabel,
  ),
  PortalDestination(
    icon: Icons.download_outlined,
    selectedIcon: Icons.download,
    label: _exportLabel,
  ),
  PortalDestination(
    icon: Icons.history_outlined,
    selectedIcon: Icons.history,
    label: _auditLabel,
  ),
  PortalDestination(
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups,
    label: _staffLabel,
  ),
];

String _loginLabel(AppLocalizations l10n) => l10n.portalNavLogin;
String _approvalsLabel(AppLocalizations l10n) => l10n.portalNavApprovals;
String _directoryLabel(AppLocalizations l10n) => l10n.portalNavDirectory;
String _catalogueLabel(AppLocalizations l10n) => l10n.portalNavCatalogue;
String _rxLabel(AppLocalizations l10n) => l10n.portalNavRxStatus;
String _equivalenceLabel(AppLocalizations l10n) => l10n.portalNavEquivalence;
String _dashboardLabel(AppLocalizations l10n) => l10n.portalNavDashboard;
String _exportLabel(AppLocalizations l10n) => l10n.portalNavExport;
String _auditLabel(AppLocalizations l10n) => l10n.portalNavAudit;
String _staffLabel(AppLocalizations l10n) => l10n.portalNavStaff;

class PortalShell extends StatefulWidget {
  const PortalShell({
    required this.locale,
    required this.onLocaleChanged,
    required this.userEmail,
    required this.idleWarning,
    required this.onStaySignedIn,
    required this.onSignOut,
    required this.onBeforeNavigate,
    required this.onActivity,
    this.directoryClient,
    this.approvalsClient,
    this.catalogueClient,
    this.curationClient,
    this.dashboardClient,
    this.exportsClient,
    super.key,
  });

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final String? userEmail;
  final bool idleWarning;
  final VoidCallback onStaySignedIn;
  final VoidCallback onSignOut;
  final bool Function() onBeforeNavigate;
  final VoidCallback onActivity;
  final PortalDirectoryClient? directoryClient;
  final PortalApprovalsClient? approvalsClient;
  final PortalCatalogueClient? catalogueClient;
  final PortalCurationClient? curationClient;
  final PortalDashboardClient? dashboardClient;
  final PortalExportsClient? exportsClient;

  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends State<PortalShell> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _select(int index) {
    if (!widget.onBeforeNavigate()) {
      return;
    }
    widget.onActivity();
    setState(() => _selectedIndex = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 1024;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        titleSpacing: isWide ? 24 : 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.portalAppTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: PortalColors.pine,
              ),
            ),
            Text(
              l10n.portalAppTagline,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: PortalColors.muted),
            ),
          ],
        ),
        leading: isWide
            ? null
            : IconButton(
                tooltip: l10n.portalMenu,
                icon: const Icon(Icons.menu),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
        actions: [
          if (isWide && widget.userEmail != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Tooltip(
                message: '${l10n.portalAuthSignedInAs} ${widget.userEmail}',
                child: Center(
                  child: Text(
                    widget.userEmail!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: PortalColors.muted),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: PopupMenuButton<Locale>(
              tooltip: l10n.portalLanguage,
              initialValue: widget.locale,
              onSelected: widget.onLocaleChanged,
              itemBuilder: (context) => [
                PopupMenuItem<Locale>(
                  value: const Locale('ar'),
                  child: Text(l10n.portalLanguageArabic),
                ),
                PopupMenuItem<Locale>(
                  value: const Locale('en'),
                  child: Text(l10n.portalLanguageEnglish),
                ),
              ],
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    widget.locale.languageCode == 'ar'
                        ? l10n.portalLanguageArabic
                        : l10n.portalLanguageEnglish,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: const Key('portalSignOut'),
            tooltip: l10n.portalAuthSignOut,
            icon: const Icon(Icons.logout),
            onPressed: widget.onSignOut,
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: isWide
          ? null
          : Drawer(
              child: SafeArea(
                child: _NavigationList(
                  selectedIndex: _selectedIndex,
                  onSelected: _select,
                ),
              ),
            ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  extended: MediaQuery.sizeOf(context).width >= 1280,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _select,
                  minExtendedWidth: 220,
                  leading: const SizedBox(height: 16),
                  destinations: [
                    for (final destination in kPortalDestinations)
                      NavigationRailDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selectedIcon),
                        label: Text(destination.label(l10n)),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _content(l10n)),
              ],
            )
          : _content(l10n),
    );
  }

  Widget _content(AppLocalizations l10n) {
    final destination = kPortalDestinations[_selectedIndex];
    final page = _selectedIndex == 4 || _selectedIndex == 5
        ? PortalCurationPage(
            client: widget.curationClient,
            initialKind: _selectedIndex == 4 ? 'rx_status' : 'equivalence',
          )
        : _selectedIndex == 6
        ? PortalDashboardPage(client: widget.dashboardClient)
        : _selectedIndex == 7
        ? PortalExportsPage(client: widget.exportsClient)
        : _selectedIndex == 3
        ? PortalCataloguePage(client: widget.catalogueClient)
        : _selectedIndex == 1
        ? PortalApprovalsPage(client: widget.approvalsClient)
        : _selectedIndex == 2
        ? PortalDirectoryPage(client: widget.directoryClient)
        : _PlaceholderPage(
            title: destination.label(l10n),
            icon: destination.selectedIcon,
            banner: l10n.portalPreviewBanner,
          );

    if (!widget.idleWarning) {
      return page;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: _IdleWarningBanner(onStaySignedIn: widget.onStaySignedIn),
        ),
        Expanded(child: page),
      ],
    );
  }
}

class _IdleWarningBanner extends StatelessWidget {
  const _IdleWarningBanner({required this.onStaySignedIn});

  final VoidCallback onStaySignedIn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      key: const Key('idleWarning'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: PortalColors.warningBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: PortalColors.warningText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.portalAuthIdleWarningTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: PortalColors.warningText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.portalAuthIdleWarningBody,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: PortalColors.warningText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            key: const Key('staySignedIn'),
            onPressed: onStaySignedIn,
            child: Text(l10n.portalAuthStaySignedIn),
          ),
        ],
      ),
    );
  }
}

class _NavigationList extends StatelessWidget {
  const _NavigationList({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (var index = 0; index < kPortalDestinations.length; index++)
          ListTile(
            leading: Icon(
              index == selectedIndex
                  ? kPortalDestinations[index].selectedIcon
                  : kPortalDestinations[index].icon,
            ),
            title: Text(kPortalDestinations[index].label(l10n)),
            selected: index == selectedIndex,
            selectedColor: PortalColors.pine,
            selectedTileColor: PortalColors.statusInBg,
            onTap: () => onSelected(index),
          ),
      ],
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({
    required this.title,
    required this.icon,
    required this.banner,
  });

  final String title;
  final IconData icon;
  final String banner;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: PortalColors.infoBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 20,
                  color: PortalColors.infoText,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    banner,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: PortalColors.infoText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 48, color: PortalColors.pine),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    key: const Key('portalPageTitle'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: PortalColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.portalNotImplemented,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: PortalColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      l10n.portalNotImplementedBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: PortalColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
