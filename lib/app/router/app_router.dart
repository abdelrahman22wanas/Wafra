import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/env.dart';
import '../../features/auth/application/auth_providers.dart';
import '../../features/about/presentation/about_page.dart';
import '../../features/barcode/presentation/barcode_link_page.dart';
import '../../features/barcode/presentation/barcode_links_page.dart';
import '../../features/barcode/presentation/barcode_scanner_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/onboarding_page.dart';
import '../../features/auth/presentation/otp_page.dart';
import '../../features/auth/presentation/role_selection_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../features/auth/presentation/verification_pending_page.dart';
import '../../features/dev/ui_kit_gallery_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/medicines/presentation/medicine_details_page.dart';
import '../../features/pharmacies/presentation/pharmacies_page.dart';
import '../../features/pharmacies/presentation/pharmacy_details_page.dart';
import '../../features/alerts/application/alerts_providers.dart';
import '../../features/alerts/presentation/alerts_page.dart';
import '../../features/pharmacy_portal/presentation/pharmacy_hours_page.dart';
import '../../features/pharmacy_portal/presentation/pharmacy_reports_page.dart';
import '../../features/pharmacy_portal/presentation/updates_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/saved/presentation/saved_page.dart';
import '../../features/search/presentation/search_page.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/models/enums.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final onboardingSeen = ref.read(onboardingSeenProvider);
      final session = ref.read(authSessionProvider);
      final location = state.matchedLocation;

      if (location == '/splash') {
        return null;
      }

      // The design-system gallery is dev-only and never reachable in release.
      if (location == '/dev/gallery' && !Env.galleryEnabled) {
        return '/';
      }

      final onAuthRoute =
          location == '/onboarding' ||
          location == '/login' ||
          location == '/otp' ||
          location == '/role';

      if (!onboardingSeen) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      if (session == null) {
        return onAuthRoute ? null : '/login';
      }

      if (session.requiresVerification) {
        return location == '/pharmacy/pending' ? null : '/pharmacy/pending';
      }

      // Signed in and past verification: leave the auth/verification screens.
      if (onAuthRoute || location == '/pharmacy/pending') {
        return session.isPharmacist ? '/updates' : '/';
      }

      // The pharmacy portal is pharmacist-only.
      if (location == '/updates' && !session.isPharmacist) {
        return '/';
      }

      // Pharmacy tools are pharmacist-only.
      if ((location == '/pharmacy/reports' || location == '/pharmacy/hours') &&
          !session.isPharmacist) {
        return '/';
      }

      // Alerts are a patient feature; pharmacists use the portal.
      if (location == '/alerts' && session.isPharmacist) {
        return '/updates';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(path: '/otp', builder: (context, state) => const OtpPage()),
      GoRoute(
        path: '/role',
        builder: (context, state) => const RoleSelectionPage(),
      ),
      GoRoute(
        path: '/pharmacy/pending',
        builder: (context, state) => const VerificationPendingPage(),
      ),
      GoRoute(
        path: '/pharmacy/reports',
        builder: (context, state) => const PharmacyReportsPage(),
      ),
      GoRoute(
        path: '/pharmacy/hours',
        builder: (context, state) => const PharmacyHoursPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (context, state) => const HomePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pharmacies',
                builder: (context, state) => const PharmaciesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/updates',
                builder: (context, state) => const UpdatesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/alerts',
                builder: (context, state) => const AlertsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/medicine/:medicineId',
        builder: (context, state) => MedicineDetailsPage(
          medicineId: state.pathParameters['medicineId']!,
          linkedByYou: state.uri.queryParameters['linked'] == '1',
        ),
      ),
      GoRoute(
        path: '/scan',
        builder: (context, state) => const BarcodeScannerPage(),
      ),
      GoRoute(
        path: '/barcode-link',
        builder: (context, state) =>
            BarcodeLinkPage(barcode: state.uri.queryParameters['code'] ?? ''),
      ),
      GoRoute(
        path: '/barcode-links',
        builder: (context, state) => const BarcodeLinksPage(),
      ),
      GoRoute(
        path: '/pharmacy/:pharmacyId',
        builder: (context, state) => PharmacyDetailsPage(
          pharmacyId: state.pathParameters['pharmacyId']!,
        ),
      ),
      GoRoute(path: '/about', builder: (context, state) => const AboutPage()),
      GoRoute(path: '/saved', builder: (context, state) => const SavedPage()),
      if (Env.galleryEnabled)
        GoRoute(
          path: '/dev/gallery',
          builder: (context, state) => const UiKitGalleryPage(),
        ),
    ],
  );
});

/// Rebuilds the router when onboarding or auth state changes so redirects re-run.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(onboardingSeenProvider, (_, _) => notifyListeners());
    ref.listen(authSessionProvider, (_, _) => notifyListeners());
  }
}

/// Bottom navigation shell. Destinations depend on role: pharmacists get the
/// portal (Updates) and Profile; patients get Home, Search, Pharmacies and
/// Profile.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isPharmacist =
        ref.watch(authSessionProvider)?.role == UserRole.pharmacist;

    // Keeps the alert monitor alive for the whole patient session.
    if (!isPharmacist) {
      ref.watch(alertMonitorProvider);
    }

    final entries = isPharmacist
        ? <_NavEntry>[
            _NavEntry(
              3,
              Icons.edit_note_outlined,
              Icons.edit_note_rounded,
              l10n.navUpdates,
            ),
            _NavEntry(
              4,
              Icons.person_outline,
              Icons.person_rounded,
              l10n.navProfile,
            ),
          ]
        : <_NavEntry>[
            _NavEntry(0, Icons.home_outlined, Icons.home_rounded, l10n.navHome),
            _NavEntry(
              1,
              Icons.search_rounded,
              Icons.search_rounded,
              l10n.navSearch,
            ),
            _NavEntry(
              2,
              Icons.local_pharmacy_outlined,
              Icons.local_pharmacy_rounded,
              l10n.navPharmacies,
            ),
            _NavEntry(
              5,
              Icons.notifications_none_rounded,
              Icons.notifications_rounded,
              l10n.navAlerts,
            ),
            _NavEntry(
              4,
              Icons.person_outline,
              Icons.person_rounded,
              l10n.navProfile,
            ),
          ];

    final current = navigationShell.currentIndex;
    final selected = entries.indexWhere((e) => e.branchIndex == current);
    final selectedIndex = selected < 0 ? 0 : selected;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          final entry = entries[index];
          navigationShell.goBranch(
            entry.branchIndex,
            initialLocation: entry.branchIndex == current,
          );
        },
        destinations: [
          for (final entry in entries)
            NavigationDestination(
              icon: Icon(entry.icon),
              selectedIcon: Icon(entry.selectedIcon),
              label: entry.label,
            ),
        ],
      ),
    );
  }
}

class _NavEntry {
  const _NavEntry(this.branchIndex, this.icon, this.selectedIcon, this.label);

  final int branchIndex;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
