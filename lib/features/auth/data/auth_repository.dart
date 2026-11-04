import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/enums.dart';
import '../domain/auth_session.dart';

/// Local persistence for the auth session and first-launch flags.
///
/// Phase 1 has no backend: a mock implementation stores the session (and a
/// fake token) in [FlutterSecureStorage] and the first-launch / onboarding flag
/// in [SharedPreferences]. A networked implementation can satisfy the same
/// contract later without touching callers.
abstract interface class AuthRepository {
  Future<AuthSession?> loadSession();

  Future<void> saveSession(AuthSession session);

  Future<void> clearSession();

  Future<bool> loadOnboardingSeen();

  Future<void> saveOnboardingSeen(bool seen);

  /// Removes the session plus every local flag this repository owns.
  Future<void> wipeLocalData();
}

class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository({
    FlutterSecureStorage? storage,
    Future<SharedPreferences> Function()? prefs,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _prefs = prefs ?? SharedPreferences.getInstance;

  final FlutterSecureStorage _storage;
  final Future<SharedPreferences> Function() _prefs;

  static const _sessionKey = 'auth_session_v1';
  static const _tokenKey = 'auth_token_v1';
  static const _onboardingKey = 'onboarding_seen_v1';

  /// Formats the session as a compact wire string (`phone|role|verified`).
  static String _encode(AuthSession session) =>
      '${session.phone}|${session.role.wire}|${session.pharmacyVerified}';

  static AuthSession? _decode(String value) {
    final parts = value.split('|');
    if (parts.length < 2 || parts[0].isEmpty) {
      return null;
    }
    final role = UserRole.fromWire(parts[1]);
    final verified = parts.length > 2 && parts[2] == 'true';
    return AuthSession(
      phone: parts[0],
      role: role,
      pharmacyVerified: verified,
    );
  }

  @override
  Future<AuthSession?> loadSession() async {
    try {
      final raw = await _storage.read(key: _sessionKey);
      if (raw == null) {
        return null;
      }
      return _decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveSession(AuthSession session) async {
    await _storage.write(key: _sessionKey, value: _encode(session));
    // Phase 1 has no real backend token; a placeholder keeps the contract.
    await _storage.write(key: _tokenKey, value: 'mock-token-${session.phone}');
  }

  @override
  Future<void> clearSession() async {
    await _storage.delete(key: _sessionKey);
    await _storage.delete(key: _tokenKey);
  }

  @override
  Future<bool> loadOnboardingSeen() async {
    try {
      final prefs = await _prefs();
      return prefs.getBool(_onboardingKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> saveOnboardingSeen(bool seen) async {
    try {
      final prefs = await _prefs();
      await prefs.setBool(_onboardingKey, seen);
    } catch (_) {
      // Best-effort; the in-memory flag still gates the current session.
    }
  }

  @override
  Future<void> wipeLocalData() async {
    await clearSession();
    try {
      final prefs = await _prefs();
      await prefs.remove(_onboardingKey);
    } catch (_) {
      // Best-effort.
    }
  }
}

/// Auth persistence. Override in tests with an in-memory fake.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => LocalAuthRepository(),
);
