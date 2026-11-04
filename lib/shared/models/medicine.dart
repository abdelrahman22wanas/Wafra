import 'package:flutter/foundation.dart';

import '../../core/config/constants.dart';
import '../../core/utils/geo_utils.dart';
import 'enums.dart';
import 'opening_hours.dart';

/// A medicine in the catalog. Alternatives are matched on the shared active
/// ingredients, form and strength (see `core/domain/medicine_matching.dart`).
@immutable
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.activeIngredients,
    this.brand,
    this.category,
    this.forms = const [],
    this.strengths = const [],
    this.packSize,
    this.referencePriceEgp,
    this.rxStatus = RxStatus.unknown,
    this.arabicName,
  });

  final String id;

  /// Display name: the English commercial name, in both UI languages. The
  /// Arabic commercial name lives in [arabicName] and is search-only.
  final String name;

  /// Search-only Arabic alias (the commercial name written phonetically). Never
  /// used for display.
  final String? arabicName;

  /// English commercial name as it appears in the source dataset. Kept
  /// alongside [name] for curation lookups (e.g. Rx overrides) that key on the
  /// untranslated brand. Null for mock/test data that has no separate brand.
  final String? brand;

  /// Active ingredients (e.g. Paracetamol, Caffeine). Matched for
  /// alternatives; never used as a search-key alongside the patient identity.
  final List<ActiveIngredient> activeIngredients;

  final String? category;
  final List<MedicineForm> forms;
  final List<String> strengths;

  /// Units per pack (e.g. 20 tablets). Used for the "500 mg · tablet · 20"
  /// summary line. Null when the pack size is unknown.
  final int? packSize;

  /// Reference price in Egyptian pounds. Null when unknown. Prices are shown
  /// for information only and may have changed.
  final double? referencePriceEgp;

  /// Defaults to [RxStatus.unknown]; never assumed to be OTC.
  final RxStatus rxStatus;

  bool get prescriptionOnly => rxStatus == RxStatus.prescriptionOnly;
  bool get isPrescription => prescriptionOnly;
  bool get isKnownOtc => rxStatus == RxStatus.otc;

  Medicine copyWith({RxStatus? rxStatus}) => Medicine(
        id: id,
        name: name,
        brand: brand,
        activeIngredients: activeIngredients,
        category: category,
        forms: forms,
        strengths: strengths,
        packSize: packSize,
        referencePriceEgp: referencePriceEgp,
        rxStatus: rxStatus ?? this.rxStatus,
        arabicName: arabicName,
      );

  @override
  bool operator ==(Object other) => other is Medicine && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

@immutable
class ActiveIngredient {
  const ActiveIngredient({
    required this.id,
    required this.name,
    this.arabicName,
  });

  final String id;

  /// English ingredient name, shown to the patient in both UI languages.
  final String name;

  /// Search-only Arabic alias (e.g. "باراسيتامول"). Never used for display.
  final String? arabicName;

  @override
  bool operator ==(Object other) =>
      other is ActiveIngredient && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A single point of sale. Phase 1 data comes from [kMockCityCenter].
@immutable
class Pharmacy {
  const Pharmacy({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.geo,
    this.opensAtMinutes = 8 * 60,
    this.closesAtMinutes = 24 * 60,
    this.isOpen24h = false,
    this.isMock = true,
    this.hours,
  });

  final String id;
  final String name;
  final String address;
  final String phone;
  final GeoPoint geo;

  /// Opening time as minutes since midnight (default 08:00). Ignored when
  /// [hours] is set.
  final int opensAtMinutes;

  /// Closing time as minutes since midnight (default 24:00 → 00:00 next day).
  /// A [closesAtMinutes] smaller than [opensAtMinutes] wraps past midnight.
  /// Ignored when [hours] is set.
  final int closesAtMinutes;

  final bool isOpen24h;

  /// Phase 1 has no real dataset; UI may surface a clearly-labelled badge.
  final bool isMock;

  /// Pharmacist-edited weekly hours. When present it takes precedence over the
  /// legacy [opensAtMinutes]/[closesAtMinutes]/[isOpen24h] fields.
  final OpeningHours? hours;

  /// Whether the pharmacy is open 24 hours, from either source.
  bool get isAlwaysOpen => hours?.isOpen24h ?? isOpen24h;

  bool isOpenAt(DateTime time) {
    final custom = hours;
    if (custom != null) {
      return custom.isOpenAt(time);
    }
    if (isOpen24h) {
      return true;
    }
    final minute = time.hour * 60 + time.minute;
    if (closesAtMinutes <= opensAtMinutes) {
      return minute >= opensAtMinutes || minute < closesAtMinutes;
    }
    return minute >= opensAtMinutes && minute < closesAtMinutes;
  }

  /// The close minute of the period open at [time], or null when closed. Falls
  /// back to [closesAtMinutes] for the legacy schedule.
  int? currentCloseMinutesAt(DateTime time) {
    final custom = hours;
    if (custom != null) {
      return custom.currentCloseMinutesAt(time);
    }
    return isOpenAt(time) ? closesAtMinutes : null;
  }

  Pharmacy withHours(OpeningHours? hours) => Pharmacy(
        id: id,
        name: name,
        address: address,
        phone: phone,
        geo: geo,
        opensAtMinutes: opensAtMinutes,
        closesAtMinutes: closesAtMinutes,
        isOpen24h: isOpen24h,
        isMock: isMock,
        hours: hours,
      );

  double kmFrom(GeoPoint anchor) => distanceKm(geo, anchor);

  @override
  bool operator ==(Object other) =>
      other is Pharmacy && other.id == id && other.hours == hours;

  @override
  int get hashCode => Object.hash(id, hours);
}