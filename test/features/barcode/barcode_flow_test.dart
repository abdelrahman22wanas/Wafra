import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/features/barcode/domain/barcode_link.dart';
import 'package:wafra/features/barcode/presentation/barcode_link_page.dart';
import 'package:wafra/features/barcode/presentation/barcode_links_page.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/models/medicine.dart';

class _FakeCatalog extends MockCatalogRepository {
  _FakeCatalog(this._medicines);

  final List<Medicine> _medicines;

  @override
  Future<List<Medicine>> allMedicines() async => _medicines;

  @override
  Future<Medicine?> medicineById(String id) async {
    for (final medicine in _medicines) {
      if (medicine.id == id) return medicine;
    }
    return null;
  }

  @override
  Future<List<Medicine>> searchMedicines(String query) async {
    return _medicines.where((m) => m.name.contains(query)).toList();
  }
}

const _paracetamol = Medicine(
  id: 'med-1',
  name: 'Paracetamol 500',
  activeIngredients: [ActiveIngredient(id: 'ing-1', name: 'Paracetamol')],
  strengths: ['500 mg'],
);
const _ibuprofen = Medicine(
  id: 'med-2',
  name: 'Ibuprofen 400',
  activeIngredients: [ActiveIngredient(id: 'ing-2', name: 'Ibuprofen')],
  strengths: ['400 mg'],
);

String linkJson(String barcode, String productId) => BarcodeLink(
  barcode: barcode,
  productId: productId,
  source: BarcodeLinkSource.user,
  createdAt: DateTime(2024),
).toJsonString();

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ar'));
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget wrap(GoRouter router) {
    return ProviderScope(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(
          _FakeCatalog(const [_paracetamol, _ibuprofen]),
        ),
      ],
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }

  GoRouter linkRouter({String code = '99999999'}) {
    return GoRouter(
      initialLocation: '/barcode-link?code=$code',
      routes: [
        GoRoute(
          path: '/barcode-link',
          builder: (_, state) => BarcodeLinkPage(
            barcode: state.uri.queryParameters['code']!,
          ),
        ),
        GoRoute(
          path: '/medicine/:id',
          builder: (_, state) => Scaffold(
            body: Text(
              'MED-${state.pathParameters['id']}'
              '-${state.uri.queryParameters['linked']}',
            ),
          ),
        ),
      ],
    );
  }

  Future<void> searchAndPick(
    WidgetTester tester, {
    required String query,
    required String result,
  }) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
    await tester.tap(find.text(result));
    await tester.pumpAndSettle();
  }

  group('BarcodeLinkPage', () {
    testWidgets('search, confirm and save links the barcode', (tester) async {
      await tester.pumpWidget(wrap(linkRouter()));
      await tester.pumpAndSettle();

      await searchAndPick(
        tester,
        query: 'Paracetamol',
        result: 'Paracetamol 500',
      );

      expect(find.text(l10n.barcodeConfirmNotice), findsOneWidget);
      await tester.tap(find.text(l10n.barcodeSaveLink));
      await tester.pumpAndSettle();

      expect(find.text('MED-med-1-1'), findsOneWidget);
    });

    testWidgets('warns when the link will replace an existing one', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'barcode_links_v1': [linkJson('99999999', 'med-2')],
      });

      await tester.pumpWidget(wrap(linkRouter()));
      await tester.pumpAndSettle();

      await searchAndPick(
        tester,
        query: 'Paracetamol',
        result: 'Paracetamol 500',
      );

      expect(find.text(l10n.barcodeLinkReplaces('Ibuprofen 400')), findsOneWidget);
    });

    testWidgets('an empty query shows a prompt and no results', (tester) async {
      await tester.pumpWidget(wrap(linkRouter()));
      await tester.pumpAndSettle();

      expect(find.text(l10n.searchNoResults), findsNothing);
      expect(find.text(l10n.barcodeLinkSearchHint), findsWidgets);
    });
  });

  group('BarcodeLinksPage', () {
    GoRouter linksRouter() {
      return GoRouter(
        initialLocation: '/barcode-links',
        routes: [
          GoRoute(
            path: '/barcode-links',
            builder: (_, _) => const BarcodeLinksPage(),
          ),
          GoRoute(
            path: '/medicine/:id',
            builder: (_, state) => Scaffold(
              body: Text('MED-${state.pathParameters['id']}'),
            ),
          ),
        ],
      );
    }

    testWidgets('shows the empty state when there are no links', (tester) async {
      await tester.pumpWidget(wrap(linksRouter()));
      await tester.pumpAndSettle();

      expect(find.text(l10n.barcodeLinksEmpty), findsOneWidget);
    });

    testWidgets('lists links and removes one', (tester) async {
      SharedPreferences.setMockInitialValues({
        'barcode_links_v1': [
          linkJson('11111111', 'med-1'),
          linkJson('22222222', 'med-2'),
        ],
      });

      await tester.pumpWidget(wrap(linksRouter()));
      await tester.pumpAndSettle();

      expect(find.text('Paracetamol 500'), findsOneWidget);
      expect(find.text('Ibuprofen 400'), findsOneWidget);
      expect(find.text(l10n.barcodePersonalNote), findsOneWidget);

      await tester.tap(find.byTooltip(l10n.barcodeLinkRemove).first);
      await tester.pumpAndSettle();

      expect(find.text('Paracetamol 500'), findsNothing);
      expect(find.text('Ibuprofen 400'), findsOneWidget);
    });

    testWidgets('tapping a link opens its medicine', (tester) async {
      SharedPreferences.setMockInitialValues({
        'barcode_links_v1': [linkJson('11111111', 'med-1')],
      });

      await tester.pumpWidget(wrap(linksRouter()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Paracetamol 500'));
      await tester.pumpAndSettle();

      expect(find.text('MED-med-1'), findsOneWidget);
    });
  });
}
