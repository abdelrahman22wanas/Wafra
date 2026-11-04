import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/widgets/widgets.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';

import 'golden_fonts.dart';
import 'golden_harness.dart';

/// RTL coverage for long English drug names, names with digits and names with a
/// slash. Regenerate with `flutter test --update-goldens test/golden`.
void main() {
  setUpAll(() async {
    GoldenHarness.fontFamily = await loadGoldenFont();
  });

  final names = <String, String>{
    'long': 'Paracetamol Extra Strength Cold and Flu Relief Tablets',
    'digits': 'Augmentin 1 GM 14 F.C. TABS.',
    'slash': 'Co-Amoxiclav 500 mg / 125 mg Film-Coated Tablets',
  };

  for (final brightness in Brightness.values) {
    final themeName = brightness == Brightness.dark ? 'dark' : 'light';
    for (final entry in names.entries) {
      testWidgets(
        'bidi medicine tile ${entry.key} ($themeName, rtl)',
        (tester) async {
          await GoldenHarness.pump(
            tester,
            SizedBox(
              width: 340,
              child: MedicineTile(
                medicine: Medicine(
                  id: 'med-bidi-${entry.key}',
                  name: entry.value,
                  activeIngredients: const [
                    ActiveIngredient(id: 'ing-bidi', name: 'Paracetamol'),
                  ],
                  forms: const [MedicineForm.tablet],
                  strengths: const ['500 mg'],
                  packSize: 20,
                ),
                inStockCount: 3,
              ),
            ),
            size: const Size(400, 200),
            brightness: brightness,
            arabic: true,
          );
          await GoldenHarness.check(
            tester,
            'bidi_${entry.key}_${themeName}_rtl',
          );
        },
      );
    }
  }
}
