/// Arabic search normalization.
/// MUST stay identical to tools/arabic_normalize.py — both run tools/tests/normalize_vectors.json.
library;

final _tashkeel = RegExp('[ؐ-ًؚ-ٰٟۖ-ۭ]');
final _punct = RegExp(r'[^\p{L}\p{N}\s_]', unicode: true);
final _spaces = RegExp(r'\s+');
const _map = {'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي', 'ة': 'ه', 'ؤ': 'و', 'ئ': 'ي'};

String normalizeArabic(String text) {
  if (text.isEmpty) return '';
  var t = text.replaceAll(_tashkeel, '').replaceAll('ـ', '');
  final b = StringBuffer();
  for (final ch in t.split('')) {
    b.write(_map[ch] ?? ch);
  }
  t = b.toString().replaceAll('ﷺ', ' ').replaceAll(_punct, ' ');
  return t.replaceAll(_spaces, ' ').trim().toLowerCase();
}

/// Tokens to AND together against the trigram FTS index. Mirrors query_tokens() in Python.
List<String> searchQueryTokens(String q) => [
      for (final t in normalizeArabic(q).split(' '))
        if (t.isNotEmpty) (t.length > 4 && t.startsWith('ال')) ? t.substring(2) : t,
    ];

/// FTS5 MATCH expression for tokens of 3+ letters. Shorter tokens must use LIKE on `norm`.
String ftsMatch(String q) =>
    searchQueryTokens(q).where((t) => t.length >= 3).map((t) => '"${t.replaceAll('"', '')}"').join(' AND ');
