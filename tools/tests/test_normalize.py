import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from arabic_normalize import normalize
def test_vectors():
    v = json.load(open(os.path.join(os.path.dirname(__file__), 'normalize_vectors.json'), encoding='utf-8'))
    for src, want in v:
        assert normalize(src) == want, (src, normalize(src), want)
if __name__ == '__main__':
    test_vectors(); print('normalize: ok')
