import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/config/env.dart';

void main() {
  group('Env.assertReleaseSafe', () {
    test('blocks a release build without the explicit pilot opt-in', () {
      expect(
        () => Env.assertReleaseSafe(isRelease: true, mocksAllowed: false),
        throwsStateError,
      );
    });

    test('allows a development build', () {
      Env.assertReleaseSafe(isRelease: false, mocksAllowed: false);
    });

    test('rejects release builds with an example privacy URL', () {
      expect(
        () => Env.assertReleaseSafe(
          isRelease: true,
          mocksAllowed: true,
          policyUrl: 'https://example.com/wafra/privacy',
        ),
        throwsStateError,
      );
      expect(
        () => Env.assertReleaseSafe(
          isRelease: true,
          mocksAllowed: true,
          policyUrl: 'https://wafra.example/privacy',
        ),
        throwsStateError,
      );
    });

    test('allows an explicit closed-pilot release with a real HTTPS URL', () {
      Env.assertReleaseSafe(
        isRelease: true,
        mocksAllowed: true,
        policyUrl: 'https://wafra.org/privacy',
      );
    });

    test('privacy URL validator requires HTTPS and a non-example host', () {
      expect(
        Env.isReleasePrivacyPolicyUrl('http://wafra.org/privacy'),
        isFalse,
      );
      expect(
        Env.isReleasePrivacyPolicyUrl('https://wafra.org/privacy'),
        isTrue,
      );
      expect(
        Env.isReleasePrivacyPolicyUrl('https://preview.wafra.test/privacy'),
        isFalse,
      );
      expect(Env.isReleasePrivacyPolicyUrl('not a URL'), isFalse);
    });
  });
}
