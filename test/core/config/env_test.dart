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

    test('allows an explicit closed-pilot release', () {
      Env.assertReleaseSafe(isRelease: true, mocksAllowed: true);
    });
  });
}
