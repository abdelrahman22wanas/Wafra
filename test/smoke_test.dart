import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/app/app.dart';
import 'package:wafra/features/auth/application/auth_providers.dart';
import 'package:wafra/features/auth/domain/auth_session.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/models/enums.dart';

void main() {
  testWidgets('signed-in patient boots into the shell', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(MockCatalogRepository()),
          appBootstrapProvider.overrideWithValue(
            const AppBootstrapData(
              onboardingSeen: true,
              session: AuthSession(
                phone: '01000000000',
                role: UserRole.patient,
              ),
            ),
          ),
        ],
        child: const WafraApp(),
      ),
    );

    // Let the splash reveal finish and its navigation timer fire.
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('first launch shows onboarding', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(MockCatalogRepository()),
          appBootstrapProvider.overrideWithValue(
            const AppBootstrapData(onboardingSeen: false),
          ),
        ],
        child: const WafraApp(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
  });
}
