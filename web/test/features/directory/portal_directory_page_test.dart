import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/core/theme/portal_theme.dart';
import 'package:wafra_admin/features/directory/portal_directory_client.dart';
import 'package:wafra_admin/features/directory/portal_directory_page.dart';
import 'package:wafra_admin/l10n/generated/app_localizations.dart';

class _FakeDirectoryClient implements PortalDirectoryClient {
  List<PortalPharmacy> pharmacies = [
    const PortalPharmacy(
      id: 'ph-1',
      name: 'Al Shifa Pharmacy',
      nameAr: 'صيدلية الشفاء',
      address: 'Tanta Street',
      addressAr: 'شارع طنطا',
      phoneMasked: '***1234',
      isVerified: false,
      isMock: false,
    ),
  ];
  final List<(String, bool, String)> updates = [];
  bool failRead = false;

  @override
  Future<List<PortalPharmacy>> listPharmacies({
    int limit = 100,
    int offset = 0,
  }) async {
    if (failRead) throw Exception('read failed');
    return pharmacies;
  }

  @override
  Future<void> setPharmacyVerified({
    required String pharmacyId,
    required bool verified,
    required String reason,
  }) async {
    updates.add((pharmacyId, verified, reason));
    pharmacies = [
      for (final pharmacy in pharmacies)
        if (pharmacy.id == pharmacyId)
          PortalPharmacy(
            id: pharmacy.id,
            name: pharmacy.name,
            nameAr: pharmacy.nameAr,
            address: pharmacy.address,
            addressAr: pharmacy.addressAr,
            phoneMasked: pharmacy.phoneMasked,
            isVerified: verified,
            isMock: pharmacy.isMock,
          )
        else
          pharmacy,
    ];
  }
}

Widget _app(PortalDirectoryClient? client) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: PortalTheme.light(),
  home: PortalDirectoryPage(client: client),
);

void main() {
  testWidgets(
    'loads searchable pharmacy rows and toggles verification with reason',
    (tester) async {
      final client = _FakeDirectoryClient();
      await tester.pumpWidget(_app(client));
      await tester.pumpAndSettle();

      expect(find.text('Al Shifa Pharmacy'), findsOneWidget);
      expect(find.text('***1234'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('directorySearch')), 'Tanta');
      expect(find.text('Al Shifa Pharmacy'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('directorySearch')),
        'missing',
      );
      expect(find.text('No pharmacies match your search.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('directorySearch')),
        'Al Shifa',
      );
      await tester.tap(find.text('Verify'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('directoryReason')),
        'Licence checked',
      );
      await tester.tap(find.byKey(const Key('directoryConfirmVerification')));
      await tester.pumpAndSettle();

      expect(client.updates, [('ph-1', true, 'Licence checked')]);
      expect(find.text('Verified'), findsOneWidget);
    },
  );

  testWidgets('shows retry after a directory read failure', (tester) async {
    final client = _FakeDirectoryClient()..failRead = true;
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();

    expect(find.text('Could not load the pharmacy directory.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('fails closed when the directory service is unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(_app(null));
    await tester.pumpAndSettle();

    expect(
      find.text('The directory service is not configured for this build.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('directoryConfirmVerification')), findsNothing);
  });
}
