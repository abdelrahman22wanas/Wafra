import 'package:app_settings/app_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/medicine.dart';
import '../data/barcode_repository.dart';
import '../domain/barcode_link.dart';
import 'mobile_scanner_device.dart';
import 'scanner_device.dart';

/// Opens the OS app settings (used after a permanent camera denial).
/// Overridable so tests do not touch platform channels.
final openAppSettingsProvider = Provider<Future<void> Function()>((ref) {
  return () => AppSettings.openAppSettings(type: AppSettingsType.settings);
});

/// Local storage for barcode → medicine links.
/// Override in tests with a fake or an in-memory repository.
final barcodeRepositoryProvider = Provider<BarcodeRepository>(
  (ref) => LocalBarcodeRepository(),
);

/// Creates a fresh [ScannerDevice] per scan screen. Overridden in tests so the
/// screen can run without a real camera.
final scannerDeviceFactoryProvider = Provider<ScannerDevice Function()>(
  (ref) => MobileScannerDevice.new,
);

/// All of this device's barcode → medicine links, keyed by barcode.
class BarcodeLinksNotifier extends AsyncNotifier<Map<String, BarcodeLink>> {
  @override
  Future<Map<String, BarcodeLink>> build() async {
    final links = await ref.watch(barcodeRepositoryProvider).allLinks();
    return {for (final link in links) link.barcode: link};
  }

  /// Links [barcode] to [productId], replacing any existing link for that
  /// barcode (one barcode maps to one medicine on this device).
  Future<void> link({required String barcode, required String productId}) async {
    final link = BarcodeLink(
      barcode: barcode,
      productId: productId,
      source: BarcodeLinkSource.user,
      createdAt: DateTime.now(),
    );
    await ref.read(barcodeRepositoryProvider).upsertLink(link);
    final current = state.value ?? const <String, BarcodeLink>{};
    state = AsyncData({...current, barcode: link});
  }

  Future<void> unlink(String barcode) async {
    await ref.read(barcodeRepositoryProvider).removeLink(barcode);
    final current = state.value ?? const <String, BarcodeLink>{};
    state = AsyncData({...current}..remove(barcode));
  }
}

final barcodeLinksProvider =
    AsyncNotifierProvider<BarcodeLinksNotifier, Map<String, BarcodeLink>>(
      BarcodeLinksNotifier.new,
    );

/// The link for [barcode], or null when unknown. Never guesses.
final barcodeLinkProvider = Provider.family<BarcodeLink?, String>((
  ref,
  barcode,
) {
  final links = ref.watch(barcodeLinksProvider).value ?? const {};
  return links[barcode];
});

/// The medicine [barcode] is linked to on this device, or null when unknown.
/// A null result must never be replaced with a guessed product.
final linkedMedicineProvider = FutureProvider.family<Medicine?, String>((
  ref,
  barcode,
) async {
  final link = ref.watch(barcodeLinkProvider(barcode));
  if (link == null) return null;
  return ref.watch(catalogRepositoryProvider).medicineById(link.productId);
});

/// One saved link with its medicine, newest first, for the links page.
typedef LinkedMedicine = ({BarcodeLink link, Medicine medicine});

final barcodeLinksListProvider = FutureProvider<List<LinkedMedicine>>((
  ref,
) async {
  final links = ref.watch(barcodeLinksProvider).value ?? const {};
  final repo = ref.watch(catalogRepositoryProvider);
  final sorted = links.values.toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final result = <LinkedMedicine>[];
  for (final link in sorted) {
    final medicine = await repo.medicineById(link.productId);
    if (medicine != null) {
      result.add((link: link, medicine: medicine));
    }
  }
  return result;
});

/// Catalog search used by the link flow. Empty until a query is entered.
final barcodeLinkSearchProvider = FutureProvider.family<List<Medicine>, String>(
  (ref, query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    return ref.watch(catalogRepositoryProvider).searchMedicines(trimmed);
  },
);

/// Camera access remembered for this session, so the permission explainer is
/// only shown until the user allows the camera once.
enum CameraAccess { unknown, granted, denied }

class CameraAccessController extends Notifier<CameraAccess> {
  @override
  CameraAccess build() => CameraAccess.unknown;

  void markGranted() => state = CameraAccess.granted;

  void markDenied() => state = CameraAccess.denied;
}

final cameraAccessProvider =
    NotifierProvider<CameraAccessController, CameraAccess>(
      CameraAccessController.new,
    );
