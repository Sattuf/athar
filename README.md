<div dir="rtl">

# أثَر — السيرة النبوية موثّقة بمصادرها

تطبيق مفتوح المصدر يعلّم سيرة النبي ﷺ للصغار والكبار، ويعمل دون إنترنت، وكل خبر فيه يعود إلى صفحته في الكتاب. المرحلة الأولى: حدث الهجرة من سيرة ابن هشام.

- **بلا تجسيد:** القصة تُروى بالمكان والأثر والضوء والخط وصوت الراوي.
- **موثّق:** كل خبر مع طبقته في الكتاب (قال ابن إسحاق، قال ابن هشام، شعر، فيه أقوال) والجزء والصفحة.
- **للعائلة:** ثلاثة مستويات للأطفال، ولوحة للوالدين، ولا حسابات ولا إعلانات ولا تتبّع.
- **كل المنصات:** أندرويد، iOS، الويب، Windows، macOS، Linux — بـ Flutter.

</div>

# Athar — the Sīra, sourced

Open-source, offline-first Flutter app teaching the life of the Prophet ﷺ to children and adults. Every item links to its page in the source. No depiction of any person. No accounts, ads or tracking.

| Start here | |
| --- | --- |
| Contributors & AI agents | [`AGENTS.md`](AGENTS.md) → your file in [`roles/`](roles/) |
| What we build and why | [`docs/PRODUCT.md`](docs/PRODUCT.md) |
| How it is built | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), [`docs/adr/`](docs/adr/) |
| Data & search | [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) |
| Screens | [`docs/SCREENS.md`](docs/SCREENS.md) |
| Work to do | [`docs/TASKS.md`](docs/TASKS.md) |
| Fix a content mistake | open an issue «تصحيح محتوى» |

## Quick start
```bash
pip install -r tools/requirements.txt
python3 -m pytest tools/tests && python3 tools/validate_content.py
python3 tools/build_pack.py content/events/hijra/hijra.json build/packs --include-drafts   # dev pack
flutter pub get   # workspace root
```

Licences: see [`docs/LICENSING.md`](docs/LICENSING.md).
