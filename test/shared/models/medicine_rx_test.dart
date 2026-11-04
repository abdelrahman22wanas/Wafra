import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';

void main() {
  const ingredient = ActiveIngredient(id: 'p', name: 'باراسيتامول');

  test('prescription status defaults to unknown, never OTC', () {
    const medicine = Medicine(
      id: '1',
      name: 'تجريبي',
      activeIngredients: [ingredient],
    );
    expect(medicine.rxStatus, RxStatus.unknown);
    expect(medicine.isKnownOtc, isFalse);
    expect(medicine.prescriptionOnly, isFalse);
  });

  test('prescription-only is reported correctly', () {
    const medicine = Medicine(
      id: '2',
      name: 'تجريبي',
      activeIngredients: [ingredient],
      rxStatus: RxStatus.prescriptionOnly,
    );
    expect(medicine.prescriptionOnly, isTrue);
    expect(medicine.isKnownOtc, isFalse);
  });

  test('only an explicit otc status counts as known OTC', () {
    const medicine = Medicine(
      id: '3',
      name: 'تجريبي',
      activeIngredients: [ingredient],
      rxStatus: RxStatus.otc,
    );
    expect(medicine.isKnownOtc, isTrue);
  });
}
