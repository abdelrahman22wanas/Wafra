import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/theme/app_theme.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';

/// Shared harness for the design-system golden tests.
///
/// Renders each widget inside the real app theme and localisations, in a fixed
/// surface, for every combination of {light, dark} x {LTR, RTL}. Animation is
/// disabled so one-shot entrances (stagger, success check, offline banner) and
/// the shimmering skeletons settle to a deterministic final frame.
class GoldenHarness {
  const GoldenHarness._();

  /// Registered golden font family name (set once in `setUpAll`).
  static String? fontFamily;

  static ThemeData theme(Brightness brightness, {bool arabic = false}) {
    return brightness == Brightness.dark
        ? AppTheme.dark(arabic: arabic, fontFamily: fontFamily)
        : AppTheme.light(arabic: arabic, fontFamily: fontFamily);
  }

  static const Key goldenKey = Key('golden');

  static Future<void> pump(
    WidgetTester tester,
    Widget child, {
    required Size size,
    Brightness brightness = Brightness.light,
    bool arabic = false,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(arabic ? 'ar' : 'en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme(brightness, arabic: arabic),
          builder: (context, appChild) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.noScaling,
              disableAnimations: true,
            ),
            child: appChild!,
          ),
          home: Material(
            color: theme(brightness, arabic: arabic).colorScheme.surface,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: RepaintBoundary(key: goldenKey, child: child),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  static Future<void> check(
    WidgetTester tester,
    String name,
  ) {
    return expectLater(
      find.byKey(goldenKey),
      matchesGoldenFile('goldens/$name.png'),
    );
  }
}
