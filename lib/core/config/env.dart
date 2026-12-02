import 'package:flutter/foundation.dart' show kReleaseMode;

/// Compile-time environment configuration.
///
/// Values are injected with `--dart-define`, e.g.:
/// `flutter run --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8080/v1`.
///
/// Phase 1 ships a single flavor; dedicated `dev` / `prod` flavors are added
/// later without changing this interface.
class Env {
  const Env._();

  /// Logical environment name (`dev`, `staging`, `prod`).
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );

  /// Base URL of the future Wafra backend.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.wafra.example/v1',
  );

  /// Public Supabase project URL used only for the anonymous curation bundle
  /// read. Leave empty to keep the app fully offline with bundled data.
  static const String curationSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  /// Supabase anon key. This is a public client key, never a service-role key.
  static const String curationSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// When true, repositories are backed by local mock data.
  ///
  /// Phase 1 always runs against mocks.
  static const bool useMocks = bool.fromEnvironment(
    'USE_MOCKS',
    defaultValue: true,
  );

  /// Fixed development OTP code used by the mocked auth flow.
  static const String devOtpCode = String.fromEnvironment(
    'DEV_OTP_CODE',
    defaultValue: '123456',
  );

  /// Explicit opt-in for shipping a release build that still uses mock data
  /// and the fixed dev OTP (e.g. a closed pilot APK). Off by default so a
  /// store build can never ship with mocks by accident.
  static const bool allowMocksInRelease = bool.fromEnvironment(
    'ALLOW_MOCKS_IN_RELEASE',
    defaultValue: false,
  );

  /// Public privacy-policy URL opened from the login screen.
  ///
  /// Placeholder only: host `docs/PRIVACY_POLICY_en.md` /
  /// `docs/PRIVACY_POLICY_ar.md` and replace this URL (or pass
  /// `--dart-define=PRIVACY_POLICY_URL=...`) before publishing.
  static const String privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://example.com/wafra/privacy',
  );

  /// Throws in release builds that would ship mocks or the dev OTP without an
  /// explicit `--dart-define=ALLOW_MOCKS_IN_RELEASE=true`.
  static void assertReleaseSafe() {
    if (kReleaseMode && useMocks && !allowMocksInRelease) {
      throw StateError(
        'Release build is using mock data and the dev OTP code. Build with '
        '--dart-define=USE_MOCKS=false, or add '
        '--dart-define=ALLOW_MOCKS_IN_RELEASE=true for a closed pilot.',
      );
    }
  }

  static bool get isDev => flavor == 'dev';
  static bool get isProd => flavor == 'prod';

  /// Whether the in-app design-system gallery route may be opened.
  ///
  /// Gated behind the dev flavor and never available in a release build, so
  /// `/dev/gallery` can never be reachable from a shipped app.
  static bool get galleryEnabled => isDev && !kReleaseMode;
}
