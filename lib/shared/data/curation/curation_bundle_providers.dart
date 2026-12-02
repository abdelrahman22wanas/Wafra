import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'curation_bundle.dart';
import 'curation_bundle_repository.dart';

final curationBundleCacheProvider = Provider<CurationBundleCache>(
  (ref) => FileCurationBundleCache(),
);

final curationBundleApiProvider = Provider<CurationBundleApi>((ref) {
  final api = SupabaseCurationBundleApi.fromEnvironment();
  ref.onDispose(api.close);
  return api;
});

final curationBundleRepositoryProvider = Provider<CurationBundleRepository>(
  (ref) => CurationBundleRepository(
    api: ref.watch(curationBundleApiProvider),
    cache: ref.watch(curationBundleCacheProvider),
  ),
);

final curationBundleProvider =
    AsyncNotifierProvider<CurationBundleController, CurationBundleSnapshot>(
      CurationBundleController.new,
    );

/// Exposes the validated bundle immediately from assets/cache and refreshes it
/// in the background after the first frame or when the app resumes.
class CurationBundleController extends AsyncNotifier<CurationBundleSnapshot>
    with WidgetsBindingObserver {
  late CurationBundleRepository _repository;

  @override
  Future<CurationBundleSnapshot> build() async {
    _repository = ref.read(curationBundleRepositoryProvider);
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));

    final initial = await _repository.loadInitial();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.mounted) unawaited(refresh());
    });
    return initial;
  }

  Future<void> refresh() async {
    final next = await _repository.refresh();
    if (ref.mounted) state = AsyncData(next);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refresh());
    }
  }
}
