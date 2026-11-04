import '../models/medicine.dart';

/// Alternative medicine matching on active ingredients.
class MedicineMatching {
  const MedicineMatching._();

  static bool isComparable(Medicine medicine) {
    if (medicine.activeIngredients.isEmpty ||
        medicine.strengths.isEmpty ||
        medicine.forms.isEmpty) {
      return false;
    }
    final ingredientCount = medicine.activeIngredients.length;
    if (ingredientCount <= 1) {
      return true;
    }
    final strengthComponents = <String>{
      for (final strength in medicine.strengths) ..._strengthComponentKeys(strength),
    };
    if (strengthComponents.isEmpty && medicine.strengths.isNotEmpty) {
      return false;
    }
    return strengthComponents.length == ingredientCount;
  }

  static List<String> _strengthComponentKeys(String strength) {
    final keys = <String>[];
    for (final part in strength.split('/')) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final normalised = trimmed.replaceAll(RegExp(r'\s+'), '').toLowerCase();
      if (normalised.isNotEmpty) keys.add(normalised);
    }
    return keys;
  }

  static String normalizeStrength(String raw) {
    final parts = raw
        .toLowerCase()
        .replaceAll('mcg', 'mcg')
        .split('/')
        .map((p) => p.replaceAll(RegExp(r'\s+'), ''))
        .where((p) => p.isNotEmpty);
    return parts.map(_normalizePart).join('/');
  }

  static final RegExp _partPattern = RegExp(r'^(\d+(?:\.\d+)?)(mcg|mg|g|ml|iu|%)?$');

  static String _normalizePart(String part) {
    final match = _partPattern.firstMatch(part);
    if (match == null) return part;
    var value = double.parse(match.group(1)!);
    var unit = match.group(2) ?? '';
    if (unit == 'g') { value *= 1000; unit = 'mg'; }
    else if (unit == 'mcg') { value /= 1000; unit = 'mg'; }
    final text = value == value.roundToDouble() ? value.round().toString() : value.toString();
    return '$text$unit';
  }

  static bool sharesIngredient(Medicine a, Medicine b) {
    if (identical(a, b) || a.id == b.id) return false;
    return a.activeIngredients.any((ia) => b.activeIngredients.any((ib) => ia.id == ib.id));
  }

  static bool sameIngredientSet(Medicine a, Medicine b) {
    final sa = a.activeIngredients.map((i) => i.id).toSet();
    final sb = b.activeIngredients.map((i) => i.id).toSet();
    return sa.isNotEmpty && sa.length == sb.length && sa.containsAll(sb);
  }

  static bool formsOverlap(Medicine a, Medicine b) => a.forms.toSet().intersection(b.forms.toSet()).isNotEmpty;

  static bool strengthsOverlap(Medicine a, Medicine b) {
    final sa = a.strengths.map(normalizeStrength).toSet();
    final sb = b.strengths.map(normalizeStrength).toSet();
    return sa.intersection(sb).isNotEmpty;
  }

  static bool _isExact(Medicine medicine, Medicine candidate) =>
      sameIngredientSet(medicine, candidate) && formsOverlap(medicine, candidate) && strengthsOverlap(medicine, candidate);

  static bool isExactEquivalent(Medicine subject, Medicine candidate) =>
      subject.id != candidate.id && isComparable(subject) && isComparable(candidate) && _isExact(subject, candidate);

  static bool isEquivalentCandidate(Medicine subject, Medicine candidate) => isExactEquivalent(subject, candidate);

  static List<Medicine> exactAlternatives(Medicine medicine, Iterable<Medicine> catalog) {
    if (!isComparable(medicine)) return const [];
    return catalog.where((c) => c.id != medicine.id && isComparable(c) && _isExact(medicine, c)).toList();
  }

  static List<Medicine> relatedAlternatives(Medicine medicine, Iterable<Medicine> catalog) {
    if (!isComparable(medicine)) return const [];
    return catalog.where((c) => isComparable(c) && sharesIngredient(medicine, c) && !_isExact(medicine, c)).toList();
  }
}



