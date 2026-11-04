import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/utils/bidi.dart';
import 'package:wafra/core/widgets/drug_name.dart';
import 'package:wafra/core/widgets/medicine_tile.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';

void main() {
  Widget wrap(Widget child, {TextDirection direction = TextDirection.rtl}) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Directionality(
        textDirection: direction,
        child: Scaffold(body: child),
      ),
    );
  }

  group('DrugName', () {
    testWidgets('forces LTR and right alignment inside an RTL layout', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const DrugName('Augmentin 1 GM 14 F.C. TABS.')),
      );

      final text = tester.widget<Text>(
        find.text('Augmentin 1 GM 14 F.C. TABS.'),
      );
      expect(text.textDirection, TextDirection.ltr);
      expect(text.textAlign, TextAlign.right);
    });

    testWidgets('keeps left alignment inside an LTR layout', (tester) async {
      await tester.pumpWidget(
        wrap(
          const DrugName('Co-Amoxiclav 500 mg / 125 mg'),
          direction: TextDirection.ltr,
        ),
      );

      final text = tester.widget<Text>(
        find.text('Co-Amoxiclav 500 mg / 125 mg'),
      );
      expect(text.textDirection, TextDirection.ltr);
      expect(text.textAlign, TextAlign.left);
    });

    testWidgets('renders long names, digits and slashes without overflow', (
      tester,
    ) async {
      const long =
          'Paracetamol Extra Strength Cold and Flu Relief Tablets 500 mg / 65 mg';
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 320,
            child: DrugName(long, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
        ),
      );
      expect(find.text(long), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('isolateLtr', () {
    test('wraps a name in FSI/PDI and leaves empty text alone', () {
      expect(isolateLtr('Panadol Extra'), '\u2068Panadol Extra\u2069');
      expect(isolateLtr(''), '');
    });
  });

  group('MedicineTile', () {
    testWidgets('shows no ingredient line when the product has none', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const MedicineTile(
            medicine: Medicine(
              id: 'med-empty',
              name: 'Abdominal Belt',
              activeIngredients: [],
              forms: [MedicineForm.tablet],
            ),
            inStockCount: 0,
          ),
        ),
      );

      expect(find.text('Abdominal Belt'), findsOneWidget);
      expect(find.text('Medicine details'), findsNothing);
    });

    testWidgets('shows the ingredient line when ingredients exist', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const MedicineTile(
            medicine: Medicine(
              id: 'med-with',
              name: 'Panadol Extra',
              activeIngredients: [
                ActiveIngredient(id: 'ing-p', name: 'Paracetamol'),
              ],
              forms: [MedicineForm.tablet],
            ),
            inStockCount: 0,
          ),
        ),
      );

      expect(find.text('Paracetamol'), findsOneWidget);
    });

    testWidgets('two packs of the same brand render different summaries', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Column(
            children: const [
              MedicineTile(
                medicine: Medicine(
                  id: 'med-24',
                  name: 'Panadol Advance',
                  activeIngredients: [
                    ActiveIngredient(id: 'ing-p', name: 'Paracetamol'),
                  ],
                  forms: [MedicineForm.tablet],
                  strengths: ['500 mg'],
                  packSize: 24,
                ),
                inStockCount: 0,
              ),
              MedicineTile(
                medicine: Medicine(
                  id: 'med-48',
                  name: 'Panadol Advance',
                  activeIngredients: [
                    ActiveIngredient(id: 'ing-p', name: 'Paracetamol'),
                  ],
                  forms: [MedicineForm.tablet],
                  strengths: ['500 mg'],
                  packSize: 48,
                ),
                inStockCount: 0,
              ),
            ],
          ),
        ),
      );

      // Same brand, so the name alone cannot tell them apart...
      expect(find.text('Panadol Advance'), findsNWidgets(2));
      // ...the strength/form/pack summary does.
      expect(find.text('500 mg · Tablet · 24'), findsOneWidget);
      expect(find.text('500 mg · Tablet · 48'), findsOneWidget);
    });

    testWidgets('Augmentin and Nebcin same-brand pairs differ in the tile', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          SingleChildScrollView(
            child: Column(
              children: const [
                MedicineTile(
                  medicine: Medicine(
                    id: 'med-aug-625',
                    name: 'Augmentin',
                    activeIngredients: [
                      ActiveIngredient(id: 'ing-amox', name: 'Amoxicillin'),
                    ],
                    forms: [MedicineForm.tablet],
                    strengths: ['625 mg'],
                    packSize: 10,
                  ),
                  inStockCount: 0,
                ),
                MedicineTile(
                  medicine: Medicine(
                    id: 'med-aug-1g',
                    name: 'Augmentin',
                    activeIngredients: [
                      ActiveIngredient(id: 'ing-amox', name: 'Amoxicillin'),
                    ],
                    forms: [MedicineForm.tablet],
                    strengths: ['1000 mg'],
                    packSize: 14,
                  ),
                  inStockCount: 0,
                ),
                MedicineTile(
                  medicine: Medicine(
                    id: 'med-nebcin-20',
                    name: 'Nebcin',
                    activeIngredients: [
                      ActiveIngredient(id: 'ing-tobra', name: 'Tobramycin'),
                    ],
                    forms: [MedicineForm.injection],
                    strengths: ['20 mg / 2 ml'],
                  ),
                  inStockCount: 0,
                ),
                MedicineTile(
                  medicine: Medicine(
                    id: 'med-nebcin-80',
                    name: 'Nebcin',
                    activeIngredients: [
                      ActiveIngredient(id: 'ing-tobra', name: 'Tobramycin'),
                    ],
                    forms: [MedicineForm.injection],
                    strengths: ['80 mg / 2 ml'],
                  ),
                  inStockCount: 0,
                ),
              ],
            ),
          ),
        ),
      );

      // Augmentin 625 mg vs 1 g: the name is shared, the summary differs.
      expect(find.text('Augmentin'), findsNWidgets(2));
      expect(find.text('625 mg · Tablet · 10'), findsOneWidget);
      expect(find.text('1000 mg · Tablet · 14'), findsOneWidget);

      // Nebcin 20 mg/2 ml vs 80 mg/2 ml: two injection concentrations.
      expect(find.text('Nebcin'), findsNWidgets(2));
      expect(find.text('20 mg / 2 ml · Injection'), findsOneWidget);
      expect(find.text('80 mg / 2 ml · Injection'), findsOneWidget);
    });
  });
}
