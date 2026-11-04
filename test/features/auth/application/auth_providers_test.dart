import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/features/auth/application/auth_providers.dart';
import 'package:wafra/features/auth/data/auth_repository.dart';
import 'package:wafra/features/auth/domain/auth_session.dart';
import 'package:wafra/shared/models/enums.dart';

/// In-memory stand-in for [AuthRepository] so tests avoid platform plugins.
class _InMemoryAuthRepository implements AuthRepository {
  AuthSession? session;
  bool onboardingSeen = false;
  int wipeCount = 0;

  @override
  Future<AuthSession?> loadSession() async => session;

  @override
  Future<void> saveSession(AuthSession value) async => session = value;

  @override
  Future<void> clearSession() async => session = null;

  @override
  Future<bool> loadOnboardingSeen() async => onboardingSeen;

  @override
  Future<void> saveOnboardingSeen(bool seen) async => onboardingSeen = seen;

  @override
  Future<void> wipeLocalData() async {
    session = null;
    onboardingSeen = false;
    wipeCount += 1;
  }
}

ProviderContainer _container({
  AppBootstrapData? bootstrap,
  _InMemoryAuthRepository? repository,
}) {
  return ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(
        repository ?? _InMemoryAuthRepository(),
      ),
      appBootstrapProvider.overrideWithValue(
        bootstrap ?? const AppBootstrapData(),
      ),
    ],
  );
}

void main() {
  group('AuthSessionNotifier', () {
    test('starts as a guest when bootstrap has no session', () {
      final container = _container();
      addTearDown(container.dispose);

      expect(container.read(authSessionProvider), isNull);
    });

    test('seeds the session from bootstrap', () {
      const session = AuthSession(
        phone: '01000000000',
        role: UserRole.pharmacist,
        pharmacyVerified: true,
      );
      final container = _container(
        bootstrap: const AppBootstrapData(onboardingSeen: true, session: session),
      );
      addTearDown(container.dispose);

      expect(container.read(authSessionProvider), session);
    });

    test('signIn normalises the phone and starts patients unverified', () async {
      final repo = _InMemoryAuthRepository();
      final container = _container(repository: repo);
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .signIn(rawPhone: '+20 101 234 5678', role: UserRole.patient);

      final session = container.read(authSessionProvider);
      expect(session?.phone, '01012345678');
      expect(session?.role, UserRole.patient);
      expect(session?.requiresVerification, isFalse);
      expect(repo.session, session);
    });

    test('a pharmacist starts pending verification', () async {
      final container = _container();
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .signIn(rawPhone: '01012345678', role: UserRole.pharmacist);

      final session = container.read(authSessionProvider);
      expect(session?.requiresVerification, isTrue);
    });

    test('setPharmacyVerified clears the verification gate and persists',
        () async {
      final repo = _InMemoryAuthRepository();
      final container = _container(repository: repo);
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .signIn(rawPhone: '01012345678', role: UserRole.pharmacist);
      await container.read(authSessionProvider.notifier).setPharmacyVerified();

      final session = container.read(authSessionProvider);
      expect(session?.requiresVerification, isFalse);
      expect(repo.session?.pharmacyVerified, isTrue);
    });

    test('signOut clears the in-memory session and storage', () async {
      final repo = _InMemoryAuthRepository();
      final container = _container(repository: repo);
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .signIn(rawPhone: '01000000000', role: UserRole.patient);
      await container.read(authSessionProvider.notifier).signOut();

      expect(container.read(authSessionProvider), isNull);
      expect(repo.session, isNull);
    });

    test('deleteAccount clears the session, wipes local data and reopens '
        'onboarding', () async {
      final repo = _InMemoryAuthRepository();
      final container = _container(
        bootstrap: const AppBootstrapData(onboardingSeen: true),
        repository: repo,
      );
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .signIn(rawPhone: '01012345678', role: UserRole.patient);
      await container.read(authSessionProvider.notifier).deleteAccount();

      expect(container.read(authSessionProvider), isNull);
      expect(container.read(onboardingSeenProvider), isFalse);
      expect(repo.wipeCount, 1);
    });
  });

  group('OnboardingController', () {
    test('defaults to false and completes to true, persisting the flag',
        () async {
      final repo = _InMemoryAuthRepository();
      final container = _container(repository: repo);
      addTearDown(container.dispose);

      expect(container.read(onboardingSeenProvider), isFalse);
      await container.read(onboardingSeenProvider.notifier).complete();

      expect(container.read(onboardingSeenProvider), isTrue);
      expect(repo.onboardingSeen, isTrue);
    });
  });

  group('PendingPhoneController', () {
    test('normalises the captured phone and clears', () {
      final container = _container();
      addTearDown(container.dispose);

      container.read(pendingPhoneProvider.notifier).set('٠١٠١٢٣٤٥٦٧٨');
      expect(container.read(pendingPhoneProvider), '01012345678');

      container.read(pendingPhoneProvider.notifier).clear();
      expect(container.read(pendingPhoneProvider), isNull);
    });
  });
}
