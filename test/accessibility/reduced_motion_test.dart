import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/theme/app_theme.dart';
import 'package:wafra/core/theme/motion.dart';
import 'package:wafra/core/widgets/widgets.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';

/// Verifies the "reduce motion" contract:
///  * [AppMotion.resolve] shortens durations to at most [AppMotion.reduced];
///  * animated widgets settle immediately with no running tickers.
void main() {
  Widget host(Widget child, {required bool reduceMotion}) {
    return ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        builder: (context, appChild) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduceMotion,
          ),
          child: appChild!,
        ),
        home: Material(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('AppMotion.resolve shortens durations when motion is reduced',
      (tester) async {
    late Duration reduced;
    late Duration normal;

    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) {
            reduced = AppMotion.resolve(context, AppMotion.slow);
            return const SizedBox.shrink();
          },
        ),
        reduceMotion: true,
      ),
    );
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) {
            normal = AppMotion.resolve(context, AppMotion.slow);
            return const SizedBox.shrink();
          },
        ),
        reduceMotion: false,
      ),
    );

    expect(reduced, lessThanOrEqualTo(AppMotion.reduced));
    expect(reduced, lessThan(normal));
    expect(normal, AppMotion.slow);
  });

  testWidgets('animated widgets settle with no running tickers under reduce',
      (tester) async {
    await tester.pumpWidget(
      host(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SuccessCheck(),
            SkeletonLoader(),
            StaggeredEntrance(index: 3, child: Text('row')),
            OfflineBanner(),
          ],
        ),
        reduceMotion: true,
      ),
    );
    // If any animation kept looping this would time out.
    await tester.pumpAndSettle();

    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton does not shimmer under reduce motion', (tester) async {
    await tester.pumpWidget(host(const SkeletonLoader(), reduceMotion: true));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton shimmers (a ticker runs) without reduce motion',
      (tester) async {
    await tester.pumpWidget(
      host(const SkeletonLoader(), reduceMotion: false),
    );
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    // Stop the loop before the test ends so no ticker leaks.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
