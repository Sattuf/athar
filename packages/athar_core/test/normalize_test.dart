import 'dart:convert';
import 'dart:io';

import 'package:athar_core/athar_core.dart';
import 'package:test/test.dart';

void main() {
  // Shared with the Python implementation: both must pass the same vectors.
  final vectors = (jsonDecode(File('../../tools/tests/normalize_vectors.json').readAsStringSync()) as List)
      .cast<List<dynamic>>();
  for (final v in vectors) {
    test('normalize "${v[0]}"', () => expect(normalizeArabic(v[0] as String), v[1]));
  }
  test('query drops article on long tokens', () => expect(searchQueryTokens('الغار ثور'), ['غار', 'ثور']));
}
