import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/validators.dart';
import '../../../shared/models/enums.dart';
import '../data/auth_repository.dart';
import '../domain/auth_session.dart';

/// Values read once at startup (before `runApp`) so router guards can be
/// synchronous. Overridden in `main()`; a guest/first-launch default keeps
/// widget tests and previews self-contained.
@immutable
class AppBootstrapData {
  const AppBootstrapData({this.onboardingSeen = false, this.session});

  final bool onboardingSeen;
  final AuthSession? session;
}

final appBootstrapProvider = Provider<AppBootstrapData>(
  (ref) => const AppBootstrapData(),
);

/// First-launch onboarding flag, persisted locally.
class OnboardingController extends Notifier<bool> {
  @override
  bool build() => ref.read(appBootstrapProvider).onboardingSeen;

  Future<void> complete() async {
    state = true;
    await ref.read(authRepositoryProvider).saveOnboardingSeen(true);
  }

  /// Used by the (mock) delete-account flow to return to onboarding.
  void reset() => state = false;
}

final onboardingSeenProvider =
    NotifierProvider<OnboardingController, bool>(OnboardingController.new);

/// The signed-in session, or null for a guest. Synchronous so it can guard
/// routes without an async flash.
class AuthSessionNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => ref.read(appBootstrapProvider).session;

  /// Signs in with a phone number (any format; normalised) and a role.
  Future<void> signIn({
    required String rawPhone,
    required UserRole role,
  }) async {
    final session = AuthSession(
      phone: normalizeEgyptianPhone(rawPhone),
      role: role,
      // Pharmacy accounts start unverified; patients never need verification.
      pharmacyVerified: false,
    );
    state = session;
    await ref.read(authRepositoryProvider).saveSession(session);
  }

  /// Development/mock verification for a pharmacy account.
  Future<void> setPharmacyVerified() async {
    final current = state;
    if (current == null) {
      return;
    }
    final next = current.copyWith(pharmacyVerified: true);
    state = next;
    await ref.read(authRepositoryProvider).saveSession(next);
  }

  Future<void> signOut() async {
    state = null;
    await ref.read(authRepositoryProvider).clearSession();
  }

  /// Mock delete-account: clears the session and every local flag, then sends
  /// the user back through onboarding. Server-side deletion is a Phase 2 item.
  Future<void> deleteAccount() async {
    state = null;
    await ref.read(authRepositoryProvider).wipeLocalData();
    ref.read(onboardingSeenProvider.notifier).reset();
  }
}

final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSession?>(
      AuthSessionNotifier.new,
    );

/// Phone number captured on the login screen and carried through OTP and role
/// selection.
class PendingPhoneController extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String rawPhone) => state = normalizeEgyptianPhone(rawPhone);

  void clear() => state = null;
}

final pendingPhoneProvider =
    NotifierProvider<PendingPhoneController, String?>(
      PendingPhoneController.new,
    );
