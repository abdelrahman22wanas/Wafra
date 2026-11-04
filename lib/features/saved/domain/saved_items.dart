import 'package:flutter/foundation.dart';

/// Ids of the medicines and pharmacies a patient saved locally.
@immutable
class SavedIds {
  const SavedIds({
    this.medicines = const <String>{},
    this.pharmacies = const <String>{},
  });

  final Set<String> medicines;
  final Set<String> pharmacies;

  SavedIds copyWith({Set<String>? medicines, Set<String>? pharmacies}) =>
      SavedIds(
        medicines: medicines ?? this.medicines,
        pharmacies: pharmacies ?? this.pharmacies,
      );

  @override
  bool operator ==(Object other) =>
      other is SavedIds &&
      setEquals(other.medicines, medicines) &&
      setEquals(other.pharmacies, pharmacies);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(medicines),
    Object.hashAllUnordered(pharmacies),
  );
}
