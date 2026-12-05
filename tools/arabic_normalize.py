"""Arabic search normalization. MUST stay identical to packages/athar_core/lib/src/arabic_normalize.dart.
The shared test vectors live in tools/tests/normalize_vectors.json and are run by BOTH test suites."""
import re
_TASHKEEL = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭ]')
_TATWEEL = 'ـ'
_MAP = str.maketrans({'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي', 'ة': 'ه', 'ؤ': 'و', 'ئ': 'ي'})
_PUNCT = re.compile(r'[^\w\s]', re.UNICODE)
_SPACES = re.compile(r'\s+')

def normalize(text: str) -> str:
    if not text:
        return ''
    t = _TASHKEEL.sub('', text).replace(_TATWEEL, '')
    t = t.translate(_MAP)
    t = t.replace('ﷺ', ' ')  # ﷺ is display-only; never part of a search key
    t = _PUNCT.sub(' ', t)
    return _SPACES.sub(' ', t).strip().lower()

def query_tokens(q: str) -> list[str]:
    """Tokens to AND together against the trigram FTS index. MUST match Dart searchQueryTokens()."""
    out = []
    for t in normalize(q).split():
        if len(t) > 4 and t.startswith('ال'):
            t = t[2:]
        out.append(t)
    return out

def fts_match(q: str) -> str:
    """FTS5 MATCH string for tokens >= 3 letters (shorter ones need LIKE)."""
    return ' AND '.join('"' + t.replace('"', '') + '"' for t in query_tokens(q) if len(t) >= 3)
