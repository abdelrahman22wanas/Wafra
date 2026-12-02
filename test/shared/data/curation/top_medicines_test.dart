import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('curated top medicines have unique, non-empty names', () {
    final raw = File('assets/mock/top_medicines.json').readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final entries = (decoded['medicines'] as List)
        .cast<Map<String, dynamic>>();

    final names = [
      for (final entry in entries)
        (entry['name'] as String? ?? '').trim().toUpperCase(),
    ];

    expect(names, isNotEmpty);
    expect(names, everyElement(isNotEmpty));
    expect(
      names.toSet().length,
      names.length,
      reason: 'duplicate curated medicine names: $names',
    );
  });
}
