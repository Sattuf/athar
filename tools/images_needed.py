"""Writes IMAGES_NEEDED.md: every picture the app looks for, at its fixed path, with an English generation prompt.

The app shows a picture as soon as its file sits at its path (no code change); until then a plain placeholder.
Pictures show places, nature and objects only: never the Prophet ﷺ, a prophet, a companion, or any human figure
(AGENTS.md rule 1). Run:  python tools/images_needed.py   (--check fails if the file is out of date: CI).
"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import event_source
from build_pack import scene_image, event_image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'IMAGES_NEEDED.md')

STYLE = ('Photorealistic, natural light, 7th-century Arabian setting, warm desert palette, calm and respectful mood. '
         'Strictly no people, no human figures, silhouettes, shadows of people, hands or faces; no animals with riders; '
         'no text, no logos, no modern objects.')

# One English subject per scene art kind (a place or an object, never a person).
ART = {
    'kaaba': 'the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard',
    'door': 'an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window',
    'palm': 'a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah',
    'tents': 'a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn',
    'coast': 'a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset',
    'ravine': 'a narrow rocky ravine between dark mountains near Makkah at night, starry sky',
    'arbour': 'a simple shaded arbour of palm fronds on palm-trunk pillars, an empty early mosque courtyard',
    'sky': 'a vast clear night sky full of stars over silent desert hills',
    'garden': 'a walled garden with grapevines and palm trees in Taif, mountain air, soft afternoon light',
    'mountain': 'a rugged granite mountain rising above a sandy plain, long shadows at sunrise',
    'wells': 'old stone-lined desert wells in a wide sandy valley, leather buckets resting on the rim',
    'sea': 'a calm Red Sea shore with a small wooden sailing boat moored, no one aboard',
    'hall': 'the interior of an ancient stone audience hall with arches, lit by oil lamps, empty',
    'cave': 'the mouth of a small rocky mountain cave high above a valley, view over distant hills',
    'valley': 'a wide dry valley between volcanic hills, a dusty track winding through it',
    'trench': 'a long freshly dug trench in sandy ground before date palms, digging tools lying beside it',
    'fort': 'ancient stone fortresses on a rocky plateau among palm groves, Khaybar oasis',
    'roof': 'flat mud-brick rooftops of an old Arabian town under the moon',
    'scroll': 'an old parchment scroll tied with a cord resting on a wooden chest, warm lamplight',
    'plain': 'an open gravel plain stretching to low mountains, heat haze, pale sky',
    'cave-bag': 'a small leather travel bag and a water skin resting at the entrance of a mountain cave',
    'hooves': 'hoof prints of a horse sinking into soft desert sand, a trail fading toward the horizon',
    'tree': 'a lone acacia tree on open ground giving shade, desert all around',
    'aqsa': 'the ancient stone hills and sacred precinct of Jerusalem at night under starlight',
    'build': 'mud bricks drying in the sun beside palm trunks and palm fronds, a building site with no one present',
    'stone': 'a large smooth dark stone set in an old stone wall, close view, soft light',
    'cell': 'a modest room of mud brick with a palm-fibre mat, a water jug and an oil lamp, empty',
    'wind': 'a strong desert wind sweeping sand over an empty camp at night, tent ropes straining',
    'cave-light': 'warm first light of dawn entering a small mountain cave from outside, rocky walls glowing',
}

# One English subject per event hero image.
HERO = {
    'mawlid': 'old Makkah valley at dawn, simple houses around the Kaaba, mountains around',
    'kafala': 'open desert pastures outside Makkah with a flock of sheep and goats grazing, no shepherd',
    'khadija': 'a trading caravan of camels without riders resting outside Makkah, bales of goods',
    'kaaba': 'the Kaaba under reconstruction with wooden beams and stones, empty site at sunset',
    'mabath': 'Mount Nur (Jabal al-Nour) above Makkah at night with the small cave of Hira',
    'sabiqun': 'a quiet house courtyard in old Makkah at night, oil lamp glowing in a doorway',
    'jahr': 'Mount Safa above old Makkah at morning, rocky slope and the valley below',
    'habasha': 'the Red Sea at dawn seen from the Arabian shore, a wooden boat on the water',
    'umar': 'an old Makkah street of stone houses at midday, an open door, bright light',
    'sahifa': 'a narrow mountain pass (shi\'b) between rocky hills near Makkah, empty and dry',
    'taif': 'the green gardens and vineyards of Taif on a mountain plateau',
    'isra': 'starry night sky over the hills of Jerusalem and the sacred precinct',
    'aqaba': 'a rocky ravine at Mina near Makkah under a starry night sky',
    'hijra': 'the desert route between Makkah and Madinah, a mountain cave in the distance, dawn light',
    'muakha': 'the first simple mosque of Madinah with palm-trunk pillars and palm-frond roof, empty',
    'badr': 'the wide sandy plain of Badr surrounded by low hills, old wells in the foreground',
    'uhud': 'Mount Uhud rising above the plain north of Madinah, a small hill before it',
    'khandaq': 'a long trench dug across the northern approach of Madinah, palm groves behind',
    'hudaybiya': 'an acacia tree on open ground at Hudaybiya near Makkah, a dry well nearby',
    'khaybar': 'the stone forts of Khaybar among palm groves on a rocky plateau',
    'mutah': 'the open plain of Mutah in southern Jordan, distant hills, overcast sky',
    'fath': 'the valley of Makkah seen from a mountain pass at dawn, the Kaaba in the distance',
    'hunayn': 'the deep valley of Hunayn between steep mountains, early morning mist',
    'tabuk': 'the oasis of Tabuk in the northern desert, a spring and date palms under scorching sun',
    'wada': 'the plain of Arafat with Mount Arafat (Jabal al-Rahma) under a clear sky, empty',
    'wafat': 'a quiet evening view over the palm groves and mud-brick houses of Madinah',
}

HEAD = '''# الصور المطلوبة — IMAGES_NEEDED

ضع كل صورة في مسارها كما هو، ثم أعد بناء التطبيق: تظهر تلقائيًا دون أي تعديل في الكود (`PlaceImage` و`EventBanner`
يتحققان من وجود الملف في `AssetManifest`). إلى أن يوضع الملف يظهر مكانها عنصر بديل هادئ يحمل اسم المشهد.

**قاعدة لا استثناء فيها:** أماكن وطبيعة وأشياء فقط. لا تصوير للنبي ﷺ ولا لأي نبي أو صحابي أو لوجوههم، ولا أي هيئة
بشرية في زمن الأحداث (لا ظلال ولا أيدٍ ولا حشود بعيدة) — AGENTS.md القاعدة 1. ترفض أي صورة فيها شيء من ذلك.

- صور الأحداث: JPG بحجم **1600×900** (نسبة 16:9)، المسار `apps/athar/assets/images/events/<id>.jpg`.
- صور المشاهد: JPG بحجم **1200×560** (نسبة 15:7 تقريبًا، تُقص من الأطراف)، المسار `apps/athar/assets/images/scenes/<id>-<n>.jpg`.
- يُضاف إلى كل وصف هذا الأسلوب المشترك:

> ''' + STYLE + '''

يُولَّد هذا الملف من المحتوى: `python tools/images_needed.py` (و`--check` في CI).
'''


def rows():
    heroes, scenes = [], []
    for f in event_source.event_dirs():
        d = event_source.load(f)[0]
        e = d['event']
        heroes.append((e['id'], e['title'], 'apps/athar/' + event_image(e['id']), HERO[e['id']]))
        for n, s in enumerate(d['scenes'], 1):
            scenes.append((e['id'], f"{e['title']} — {s['title']}", 'apps/athar/' + scene_image(e['id'], n), ART[s['art']], s.get('draw', '')))
    return heroes, scenes


def render():
    heroes, scenes = rows()
    out = [HEAD, f'\n## صور الأحداث ({len(heroes)})\n', '| الملف | المسار | الحجم | النسبة | الفصل | Prompt (English) |', '|---|---|---|---|---|---|']
    for eid, title, path, prompt in heroes:
        out.append(f'| `{eid}.jpg` | `{path}` | 1600×900 | 16:9 | {title} | {prompt}. |')
    out += [f'\n## صور المشاهد ({len(scenes)})\n', '| الملف | المسار | الحجم | النسبة | الفصل والمشهد | Prompt (English) |', '|---|---|---|---|---|---|']
    for eid, title, path, prompt, draw in scenes:
        hint = f' (المكان: {draw})' if draw else ''
        out.append(f'| `{os.path.basename(path)}` | `{path}` | 1200×560 | 15:7 | {title}{hint} | {prompt}. |')
    return '\n'.join(out) + '\n'


def main(argv):
    text = render()
    if '--check' in argv:
        cur = open(OUT, encoding='utf-8').read() if os.path.exists(OUT) else ''
        if cur != text:
            print('IMAGES_NEEDED.md is out of date: run python tools/images_needed.py'); return 1
        print('ok IMAGES_NEEDED.md'); return 0
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f: f.write(text)
    h, s = rows(); print(f'wrote IMAGES_NEEDED.md: {len(h)} event images, {len(s)} scene images'); return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
