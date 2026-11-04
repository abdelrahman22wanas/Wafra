import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/medicine.dart';
import '../../../shared/models/opening_hours.dart';
import '../../../shared/models/stock_dispute.dart';
import '../../../shared/models/stock_update.dart';
import '../../auth/application/auth_providers.dart';
import '../data/sync_repository.dart';
import 'pharmacy_tools.dart';

/// Local outbox of stock updates recorded while offline (mock, device-only).
final syncRepositoryProvider = Provider<SyncRepository>(
  (ref) => LocalSyncRepository(),
);

/// Mock connectivity. Defaults to online; the pharmacy tool exposes a dev
/// toggle so the offline queue can be demonstrated.
class ConnectivityController extends Notifier<bool> {
  @override
  bool build() => true;

  void setOnline(bool value) => state = value;
}

final connectivityProvider = NotifierProvider<ConnectivityController, bool>(
  ConnectivityController.new,
);

/// The queued (not-yet-synced) updates, newest first.
class PendingUpdatesNotifier extends AsyncNotifier<List<PharmacyStockUpdate>> {
  @override
  Future<List<PharmacyStockUpdate>> build() {
    return ref.watch(syncRepositoryProvider).pending();
  }

  Future<void> refresh() async {
    state = AsyncData(await ref.read(syncRepositoryProvider).pending());
  }
}

final pendingUpdatesProvider =
    AsyncNotifierProvider<PendingUpdatesNotifier, List<PharmacyStockUpdate>>(
      PendingUpdatesNotifier.new,
    );

/// The single writer for the signed-in pharmacy's own stock.
final pharmacyToolsProvider = Provider<PharmacyTools>((ref) {
  return PharmacyTools(
    catalog: ref.watch(catalogRepositoryProvider),
    sync: ref.watch(syncRepositoryProvider),
    isOnline: () => ref.read(connectivityProvider),
  );
});

/// The pharmacy account bound to this session, or null for patients and
/// unverified pharmacy accounts.
///
/// Phase 1 has no account↔pharmacy backend link, so the binding is derived
/// deterministically from the account phone and labelled mock in the UI.
final myPharmacyProvider = FutureProvider<Pharmacy?>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null ||
      !session.isPharmacist ||
      session.requiresVerification) {
    return null;
  }
  final pharmacies = await ref.watch(catalogRepositoryProvider).allPharmacies();
  if (pharmacies.isEmpty) {
    return null;
  }
  return pharmacies[_phoneHash(session.phone) % pharmacies.length];
});

/// Convenience accessor for the bound pharmacy id (null until resolved).
final myPharmacyIdProvider = Provider<String?>(
  (ref) => ref.watch(myPharmacyProvider).value?.id,
);

int _phoneHash(String phone) {
  var hash = 0;
  for (final unit in phone.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash;
}

/// Maximum number of search hits shown on the stock tool.
const int kPortalSearchLimit = 12;

/// Catalog search for the stock tool. Empty query returns nothing so the page
/// shows the recent items instead of the whole catalog.
final portalSearchProvider = FutureProvider.family<List<Medicine>, String>((
  ref,
  query,
) async {
  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    return const [];
  }
  final repo = ref.watch(catalogRepositoryProvider);
  return (await repo.searchMedicines(trimmed))
      .take(kPortalSearchLimit)
      .toList();
});

const _recentPortalItemsKey = 'pharmacy_recent_items_v1';
const int _recentPortalItemsLimit = 8;

/// Recently touched medicines on the stock tool, newest first (device-only).
class RecentPortalItemsNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() => _load();

  Future<List<String>> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_recentPortalItemsKey) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<void> add(String medicineId) async {
    final current = state.value ?? const <String>[];
    final next = [
      medicineId,
      ...current.where((id) => id != medicineId),
    ].take(_recentPortalItemsLimit).toList();
    state = AsyncData(next);
    await _save(next);
  }

  Future<void> _save(List<String> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (items.isEmpty) {
        await prefs.remove(_recentPortalItemsKey);
      } else {
        await prefs.setStringList(_recentPortalItemsKey, items);
      }
    } catch (_) {
      // Best-effort persistence.
    }
  }
}

final recentPortalItemsProvider =
    AsyncNotifierProvider<RecentPortalItemsNotifier, List<String>>(
      RecentPortalItemsNotifier.new,
    );

/// A medicine the pharmacy recently touched, with its current report there.
typedef PortalUpdateItem = ({
  Medicine medicine,
  PharmacyStockUpdate? update,
  PharmacyDispute? dispute,
});

/// The pharmacy's recent items resolved for [pharmacyId].
final portalRecentUpdatesProvider =
    FutureProvider.family<List<PortalUpdateItem>, String>((
      ref,
      pharmacyId,
    ) async {
      ref.watch(stockVersionProvider);
      final ids = ref.watch(recentPortalItemsProvider).value ?? const <String>[];
      if (ids.isEmpty) {
        return const [];
      }
      final repo = ref.watch(catalogRepositoryProvider);
      final items = <PortalUpdateItem>[];
      for (final id in ids) {
        final medicine = await repo.medicineById(id);
        if (medicine == null) {
          continue;
        }
        items.add((
          medicine: medicine,
          update: await repo.latestUpdate(pharmacyId, id),
          dispute: await repo.latestDispute(pharmacyId, id),
        ));
      }
      return items;
    });

/// A patient report with the medicine it concerns.
typedef PortalReport = ({PharmacyDispute dispute, Medicine medicine});

/// Active patient reports for [pharmacyId], newest first.
final pharmacyReportsProvider =
    FutureProvider.family<List<PortalReport>, String>((ref, pharmacyId) async {
      ref.watch(stockVersionProvider);
      final repo = ref.watch(catalogRepositoryProvider);
      final disputes = await repo.disputesFor(pharmacyId);
      final now = DateTime.now();
      final active = disputes.where((d) => d.isActiveAt(now)).toList()
        ..sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
      final reports = <PortalReport>[];
      for (final dispute in active) {
        final medicine = await repo.medicineById(dispute.medicineId);
        if (medicine != null) {
          reports.add((dispute: dispute, medicine: medicine));
        }
      }
      return reports;
    });

/// The latest patient dispute for one (pharmacy, medicine) pair, or null.
final portalDisputeProvider =
    FutureProvider.family<PharmacyDispute?, MedicineStockKey>((ref, key) async {
      ref.watch(stockVersionProvider);
      return ref
          .watch(catalogRepositoryProvider)
          .latestDispute(key.pharmacyId, key.medicineId);
    });

/// The pharmacy's current opening hours: the saved schedule, or a default
/// derived from the pharmacy's legacy fields.
final pharmacyHoursProvider =
    FutureProvider.family<OpeningHours, String>((ref, pharmacyId) async {
      ref.watch(hoursVersionProvider);
      final repo = ref.watch(catalogRepositoryProvider);
      final saved = await repo.hoursFor(pharmacyId);
      if (saved != null) {
        return saved;
      }
      return _defaultHoursFor(await repo.pharmacyById(pharmacyId));
    });

OpeningHours _defaultHoursFor(Pharmacy? pharmacy) {
  if (pharmacy == null) {
    return OpeningHours.standard();
  }
  if (pharmacy.isOpen24h) {
    return OpeningHours(
      days: List<DayHours>.generate(
        7,
        (_) => const DayHours(
          periods: [TimePeriod(openMinutes: 0, closeMinutes: 24 * 60)],
        ),
      ),
    );
  }
  return OpeningHours(
    days: List<DayHours>.generate(
      7,
      (_) => DayHours(
        periods: [
          TimePeriod(
            openMinutes: pharmacy.opensAtMinutes,
            closeMinutes: pharmacy.closesAtMinutes,
          ),
        ],
      ),
    ),
  );
}
