import 'package:flutter/foundation.dart' show kDebugMode, kReleaseMode;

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

  /// When true, repositories are backed by local mock data.
  ///
  /// Phase 1 always runs against mocks. This flag is informational for now:
  /// it must not be used to bypass [assertReleaseSafe], because the auth flow
  /// is still local and accepts [devOtpCode] regardless of this value.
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
  /// Placeholder only. Set a publicly hosted policy with
  /// `--dart-define=PRIVACY_POLICY_URL=https://...` before release builds.
  static const String privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://example.com/wafra/privacy',
  );

  /// Throws in release builds that would ship the local mock auth/data stack
  /// without an explicit `--dart-define=ALLOW_MOCKS_IN_RELEASE=true`.
  ///
  /// [isRelease] and [mocksAllowed] are injectable for tests; production call
  /// sites should use the defaults.
  static void assertReleaseSafe({
    bool? isRelease,
    bool? mocksAllowed,
    String? policyUrl,
  }) {
    final release = isRelease ?? kReleaseMode;
    final allowed = mocksAllowed ?? allowMocksInRelease;
    if (release && !allowed) {
      throw StateError(
        'Release build is still using the mock auth/data stack. Add '
        '--dart-define=ALLOW_MOCKS_IN_RELEASE=true for a closed pilot, or wire '
        'the real backend before shipping.',
      );
    }
    if (release && !isReleasePrivacyPolicyUrl(policyUrl ?? privacyPolicyUrl)) {
      throw StateError(
        'Release build needs a public HTTPS privacy policy URL. Add '
        '--dart-define=PRIVACY_POLICY_URL=https://your-domain/policy before '
        'building.',
      );
    }
  }

  /// Rejects known placeholder domains and non-HTTPS URLs for release builds.
  static bool isReleasePrivacyPolicyUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.path.isEmpty) {
      return false;
    }
    final host = uri.host.toLowerCase();
    return host != 'example.com' &&
        host != 'example.net' &&
        host != 'example.org' &&
        !host.endsWith('.example') &&
        host != 'localhost' &&
        !host.endsWith('.localhost') &&
        !host.endsWith('.test') &&
        !host.endsWith('.invalid');
  }

  /// Whether development-only OTP hints may be shown.
  static bool get showDevOtpHint => kDebugMode;

  static bool get isDev => flavor == 'dev';
  static bool get isProd => flavor == 'prod';

  /// Whether the in-app design-system gallery route may be opened.
  ///
  /// Gated behind the dev flavor and never available in a release build, so
  /// `/dev/gallery` can never be reachable from a shipped app.
  static bool get galleryEnabled => isDev && !kReleaseMode;
}
