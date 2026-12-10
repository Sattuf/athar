# الصور المطلوبة — IMAGES_NEEDED

ضع كل صورة في مسارها كما هو، ثم أعد بناء التطبيق: تظهر تلقائيًا دون أي تعديل في الكود (`PlaceImage` و`EventBanner`
يتحققان من وجود الملف في `AssetManifest`). إلى أن يوضع الملف يظهر مكانها عنصر بديل هادئ يحمل اسم المشهد.

**قاعدة لا استثناء فيها:** أماكن وطبيعة وأشياء فقط. لا تصوير للنبي ﷺ ولا لأي نبي أو صحابي أو لوجوههم، ولا أي هيئة
بشرية في زمن الأحداث (لا ظلال ولا أيدٍ ولا حشود بعيدة) — AGENTS.md القاعدة 1. ترفض أي صورة فيها شيء من ذلك.

- صور الأحداث: JPG بحجم **1600×900** (نسبة 16:9)، المسار `apps/athar/assets/images/events/<id>.jpg`.
- صور المشاهد: JPG بحجم **1200×560** (نسبة 15:7 تقريبًا، تُقص من الأطراف)، المسار `apps/athar/assets/images/scenes/<id>-<n>.jpg`.
- يُضاف إلى كل وصف هذا الأسلوب المشترك:

> Photorealistic, natural light, 7th-century Arabian setting, warm desert palette, calm and respectful mood. Strictly no people, no human figures, silhouettes, shadows of people, hands or faces; no animals with riders; no text, no logos, no modern objects.

يُولَّد هذا الملف من المحتوى: `python tools/images_needed.py` (و`--check` في CI).


## صور الأحداث (26)

| الملف | المسار | الحجم | النسبة | الفصل | Prompt (English) |
|---|---|---|---|---|---|
| `aqaba.jpg` | `apps/athar/assets/images/events/aqaba.jpg` | 1600×900 | 16:9 | بيعتا العقبة | a rocky ravine at Mina near Makkah under a starry night sky. |
| `badr.jpg` | `apps/athar/assets/images/events/badr.jpg` | 1600×900 | 16:9 | غزوة بدر | the wide sandy plain of Badr surrounded by low hills, old wells in the foreground. |
| `fath.jpg` | `apps/athar/assets/images/events/fath.jpg` | 1600×900 | 16:9 | فتح مكة | the valley of Makkah seen from a mountain pass at dawn, the Kaaba in the distance. |
| `habasha.jpg` | `apps/athar/assets/images/events/habasha.jpg` | 1600×900 | 16:9 | الهجرة إلى الحبشة | the Red Sea at dawn seen from the Arabian shore, a wooden boat on the water. |
| `hijra.jpg` | `apps/athar/assets/images/events/hijra.jpg` | 1600×900 | 16:9 | الهجرة إلى المدينة | the desert route between Makkah and Madinah, a mountain cave in the distance, dawn light. |
| `hudaybiya.jpg` | `apps/athar/assets/images/events/hudaybiya.jpg` | 1600×900 | 16:9 | صلح الحديبية | an acacia tree on open ground at Hudaybiya near Makkah, a dry well nearby. |
| `hunayn.jpg` | `apps/athar/assets/images/events/hunayn.jpg` | 1600×900 | 16:9 | غزوة حنين والطائف | the deep valley of Hunayn between steep mountains, early morning mist. |
| `isra.jpg` | `apps/athar/assets/images/events/isra.jpg` | 1600×900 | 16:9 | الإسراء والمعراج | starry night sky over the hills of Jerusalem and the sacred precinct. |
| `jahr.jpg` | `apps/athar/assets/images/events/jahr.jpg` | 1600×900 | 16:9 | الجهر بالدعوة وأذى قريش | Mount Safa above old Makkah at morning, rocky slope and the valley below. |
| `kaaba.jpg` | `apps/athar/assets/images/events/kaaba.jpg` | 1600×900 | 16:9 | بناء الكعبة ووضع الحجر | the Kaaba under reconstruction with wooden beams and stones, empty site at sunset. |
| `kafala.jpg` | `apps/athar/assets/images/events/kafala.jpg` | 1600×900 | 16:9 | في كفالة أبي طالب | open desert pastures outside Makkah with a flock of sheep and goats grazing, no shepherd. |
| `khadija.jpg` | `apps/athar/assets/images/events/khadija.jpg` | 1600×900 | 16:9 | الزواج بخديجة | a trading caravan of camels without riders resting outside Makkah, bales of goods. |
| `khandaq.jpg` | `apps/athar/assets/images/events/khandaq.jpg` | 1600×900 | 16:9 | غزوة الخندق | a long trench dug across the northern approach of Madinah, palm groves behind. |
| `khaybar.jpg` | `apps/athar/assets/images/events/khaybar.jpg` | 1600×900 | 16:9 | فتح خيبر | the stone forts of Khaybar among palm groves on a rocky plateau. |
| `mabath.jpg` | `apps/athar/assets/images/events/mabath.jpg` | 1600×900 | 16:9 | المبعث وبدء الوحي | Mount Nur (Jabal al-Nour) above Makkah at night with the small cave of Hira. |
| `mawlid.jpg` | `apps/athar/assets/images/events/mawlid.jpg` | 1600×900 | 16:9 | المولد والرضاعة | old Makkah valley at dawn, simple houses around the Kaaba, mountains around. |
| `muakha.jpg` | `apps/athar/assets/images/events/muakha.jpg` | 1600×900 | 16:9 | المؤاخاة والأذان | the first simple mosque of Madinah with palm-trunk pillars and palm-frond roof, empty. |
| `mutah.jpg` | `apps/athar/assets/images/events/mutah.jpg` | 1600×900 | 16:9 | غزوة مؤتة | the open plain of Mutah in southern Jordan, distant hills, overcast sky. |
| `sabiqun.jpg` | `apps/athar/assets/images/events/sabiqun.jpg` | 1600×900 | 16:9 | السابقون إلى الإسلام | a quiet house courtyard in old Makkah at night, oil lamp glowing in a doorway. |
| `sahifa.jpg` | `apps/athar/assets/images/events/sahifa.jpg` | 1600×900 | 16:9 | الصحيفة والحصار في الشعب | a narrow mountain pass (shi'b) between rocky hills near Makkah, empty and dry. |
| `tabuk.jpg` | `apps/athar/assets/images/events/tabuk.jpg` | 1600×900 | 16:9 | غزوة تبوك | the oasis of Tabuk in the northern desert, a spring and date palms under scorching sun. |
| `taif.jpg` | `apps/athar/assets/images/events/taif.jpg` | 1600×900 | 16:9 | عام الحزن والطائف | the green gardens and vineyards of Taif on a mountain plateau. |
| `uhud.jpg` | `apps/athar/assets/images/events/uhud.jpg` | 1600×900 | 16:9 | غزوة أحد | Mount Uhud rising above the plain north of Madinah, a small hill before it. |
| `umar.jpg` | `apps/athar/assets/images/events/umar.jpg` | 1600×900 | 16:9 | إسلام حمزة وعمر | an old Makkah street of stone houses at midday, an open door, bright light. |
| `wada.jpg` | `apps/athar/assets/images/events/wada.jpg` | 1600×900 | 16:9 | حجة الوداع | the plain of Arafat with Mount Arafat (Jabal al-Rahma) under a clear sky, empty. |
| `wafat.jpg` | `apps/athar/assets/images/events/wafat.jpg` | 1600×900 | 16:9 | وفاة النبي ﷺ | a quiet evening view over the palm groves and mud-brick houses of Madinah. |

## صور المشاهد (107)

| الملف | المسار | الحجم | النسبة | الفصل والمشهد | Prompt (English) |
|---|---|---|---|---|---|
| `aqaba-1.jpg` | `apps/athar/assets/images/scenes/aqaba-1.jpg` | 1200×560 | 15:7 | بيعتا العقبة — ستة من يثرب (المكان: شِعب بين جبال مكة) | a narrow rocky ravine between dark mountains near Makkah at night, starry sky. |
| `aqaba-2.jpg` | `apps/athar/assets/images/scenes/aqaba-2.jpg` | 1200×560 | 15:7 | بيعتا العقبة — البيعة الأولى (المكان: شِعب بين جبال مكة) | a narrow rocky ravine between dark mountains near Makkah at night, starry sky. |
| `aqaba-3.jpg` | `apps/athar/assets/images/scenes/aqaba-3.jpg` | 1200×560 | 15:7 | بيعتا العقبة — مصعب المعلّم (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `aqaba-4.jpg` | `apps/athar/assets/images/scenes/aqaba-4.jpg` | 1200×560 | 15:7 | بيعتا العقبة — أنا منكم وأنتم مني (المكان: شِعب بين جبال مكة) | a narrow rocky ravine between dark mountains near Makkah at night, starry sky. |
| `badr-1.jpg` | `apps/athar/assets/images/scenes/badr-1.jpg` | 1200×560 | 15:7 | غزوة بدر — الخروج (المكان: طريق في الصحراء وآثار إبل) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `badr-2.jpg` | `apps/athar/assets/images/scenes/badr-2.jpg` | 1200×560 | 15:7 | غزوة بدر — نحن معك (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `badr-3.jpg` | `apps/athar/assets/images/scenes/badr-3.jpg` | 1200×560 | 15:7 | غزوة بدر — عند الماء (المكان: آبار ماء وكثبان رمل) | old stone-lined desert wells in a wide sandy valley, leather buckets resting on the rim. |
| `badr-4.jpg` | `apps/athar/assets/images/scenes/badr-4.jpg` | 1200×560 | 15:7 | غزوة بدر — أبشر (المكان: آبار ماء وكثبان رمل) | old stone-lined desert wells in a wide sandy valley, leather buckets resting on the rim. |
| `fath-1.jpg` | `apps/athar/assets/images/scenes/fath-1.jpg` | 1200×560 | 15:7 | فتح مكة — عشرة آلاف (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `fath-2.jpg` | `apps/athar/assets/images/scenes/fath-2.jpg` | 1200×560 | 15:7 | فتح مكة — من أغلق بابه فهو آمن (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `fath-3.jpg` | `apps/athar/assets/images/scenes/fath-3.jpg` | 1200×560 | 15:7 | فتح مكة — حول البيت (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `fath-4.jpg` | `apps/athar/assets/images/scenes/fath-4.jpg` | 1200×560 | 15:7 | فتح مكة — اذهبوا فأنتم الطلقاء (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `habasha-1.jpg` | `apps/athar/assets/images/scenes/habasha-1.jpg` | 1200×560 | 15:7 | الهجرة إلى الحبشة — ملك لا يُظلم عنده أحد (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `habasha-2.jpg` | `apps/athar/assets/images/scenes/habasha-2.jpg` | 1200×560 | 15:7 | الهجرة إلى الحبشة — عبر البحر (المكان: بحر وسفينة بشراع) | a calm Red Sea shore with a small wooden sailing boat moored, no one aboard. |
| `habasha-3.jpg` | `apps/athar/assets/images/scenes/habasha-3.jpg` | 1200×560 | 15:7 | الهجرة إلى الحبشة — كلام جعفر (المكان: مجلس ملك بأقواس وستائر) | the interior of an ancient stone audience hall with arches, lit by oil lamps, empty. |
| `habasha-4.jpg` | `apps/athar/assets/images/scenes/habasha-4.jpg` | 1200×560 | 15:7 | الهجرة إلى الحبشة — بخير دار (المكان: مجلس ملك بأقواس وستائر) | the interior of an ancient stone audience hall with arches, lit by oil lamps, empty. |
| `hijra-1.jpg` | `apps/athar/assets/images/scenes/hijra-1.jpg` | 1200×560 | 15:7 | الهجرة إلى المدينة — ليلة الخروج (المكان: باب صغير في ظهر بيت بمكة، ليل ونجوم) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `hijra-2.jpg` | `apps/athar/assets/images/scenes/hijra-2.jpg` | 1200×560 | 15:7 | الهجرة إلى المدينة — غار ثور (المكان: فم الغار في جبل، ليل) | the mouth of a small rocky mountain cave high above a valley, view over distant hills. |
| `hijra-3.jpg` | `apps/athar/assets/images/scenes/hijra-3.jpg` | 1200×560 | 15:7 | الهجرة إلى المدينة — أهل الوفاء (المكان: غنم عند سفح الجبل، أثر تمحوه الغنم، سفرة معلقة) | a small leather travel bag and a water skin resting at the entrance of a mountain cave. |
| `hijra-4.jpg` | `apps/athar/assets/images/scenes/hijra-4.jpg` | 1200×560 | 15:7 | الهجرة إلى المدينة — طريق الساحل (المكان: ساحل عند الفجر، آثار أخفاف إبل نحو الشمال) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `hijra-5.jpg` | `apps/athar/assets/images/scenes/hijra-5.jpg` | 1200×560 | 15:7 | الهجرة إلى المدينة — سراقة (المكان: حوافر غائصة في الرمل، غبار يعلو) | hoof prints of a horse sinking into soft desert sand, a trail fading toward the horizon. |
| `hijra-6.jpg` | `apps/athar/assets/images/scenes/hijra-6.jpg` | 1200×560 | 15:7 | الهجرة إلى المدينة — قباء (المكان: نخلة وظلها في الضحى، حرّة سوداء) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `hijra-7.jpg` | `apps/athar/assets/images/scenes/hijra-7.jpg` | 1200×560 | 15:7 | الهجرة إلى المدينة — المدينة (المكان: المربد ثم عريش المسجد من جذوع النخل — لا تُرسم الناقة) | a simple shaded arbour of palm fronds on palm-trunk pillars, an empty early mosque courtyard. |
| `hudaybiya-1.jpg` | `apps/athar/assets/images/scenes/hudaybiya-1.jpg` | 1200×560 | 15:7 | صلح الحديبية — إلى العمرة (المكان: طريق في الصحراء وآثار إبل) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `hudaybiya-2.jpg` | `apps/athar/assets/images/scenes/hudaybiya-2.jpg` | 1200×560 | 15:7 | صلح الحديبية — لا أطوف قبله (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `hudaybiya-3.jpg` | `apps/athar/assets/images/scenes/hudaybiya-3.jpg` | 1200×560 | 15:7 | صلح الحديبية — تحت الشجرة (المكان: شجرة سَمُر وحيدة في سهل الحديبية) | a lone acacia tree on open ground giving shade, desert all around. |
| `hudaybiya-4.jpg` | `apps/athar/assets/images/scenes/hudaybiya-4.jpg` | 1200×560 | 15:7 | صلح الحديبية — صلح عشر سنين (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `hunayn-1.jpg` | `apps/athar/assets/images/scenes/hunayn-1.jpg` | 1200×560 | 15:7 | غزوة حنين والطائف — عارية مضمونة (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `hunayn-2.jpg` | `apps/athar/assets/images/scenes/hunayn-2.jpg` | 1200×560 | 15:7 | غزوة حنين والطائف — في الوادي (المكان: وادٍ بين جبال وعرة) | a wide dry valley between volcanic hills, a dusty track winding through it. |
| `hunayn-3.jpg` | `apps/athar/assets/images/scenes/hunayn-3.jpg` | 1200×560 | 15:7 | غزوة حنين والطائف — لبيك لبيك (المكان: وادٍ بين جبال وعرة) | a wide dry valley between volcanic hills, a dusty track winding through it. |
| `hunayn-4.jpg` | `apps/athar/assets/images/scenes/hunayn-4.jpg` | 1200×560 | 15:7 | غزوة حنين والطائف — رضينا (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `isra-1.jpg` | `apps/athar/assets/images/scenes/isra-1.jpg` | 1200×560 | 15:7 | الإسراء والمعراج — رحلة في ليلة (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `isra-2.jpg` | `apps/athar/assets/images/scenes/isra-2.jpg` | 1200×560 | 15:7 | الإسراء والمعراج — في بيت المقدس (المكان: ساحة المسجد الأقصى وأسواره) | the ancient stone hills and sacred precinct of Jerusalem at night under starlight. |
| `isra-3.jpg` | `apps/athar/assets/images/scenes/isra-3.jpg` | 1200×560 | 15:7 | الإسراء والمعراج — خمس صلوات (المكان: سماء ليل صافية بالنجوم فوق جبال) | a vast clear night sky full of stars over silent desert hills. |
| `isra-4.jpg` | `apps/athar/assets/images/scenes/isra-4.jpg` | 1200×560 | 15:7 | الإسراء والمعراج — الصدّيق (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `jahr-1.jpg` | `apps/athar/assets/images/scenes/jahr-1.jpg` | 1200×560 | 15:7 | الجهر بالدعوة وأذى قريش — الدعوة جهرًا (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `jahr-2.jpg` | `apps/athar/assets/images/scenes/jahr-2.jpg` | 1200×560 | 15:7 | الجهر بالدعوة وأذى قريش — الشمس والقمر (المكان: سماء ليل صافية بالنجوم فوق جبال) | a vast clear night sky full of stars over silent desert hills. |
| `jahr-3.jpg` | `apps/athar/assets/images/scenes/jahr-3.jpg` | 1200×560 | 15:7 | الجهر بالدعوة وأذى قريش — لا أسلمك أبدًا (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `jahr-4.jpg` | `apps/athar/assets/images/scenes/jahr-4.jpg` | 1200×560 | 15:7 | الجهر بالدعوة وأذى قريش — أريد ما أريد لله (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `kaaba-1.jpg` | `apps/athar/assets/images/scenes/kaaba-1.jpg` | 1200×560 | 15:7 | بناء الكعبة ووضع الحجر — الكعبة بلا سقف (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `kaaba-2.jpg` | `apps/athar/assets/images/scenes/kaaba-2.jpg` | 1200×560 | 15:7 | بناء الكعبة ووضع الحجر — حجرًا فوق حجر (المكان: جدران الكعبة نصف مبنية وأكوام حجارة) | mud bricks drying in the sun beside palm trunks and palm fronds, a building site with no one present. |
| `kaaba-3.jpg` | `apps/athar/assets/images/scenes/kaaba-3.jpg` | 1200×560 | 15:7 | بناء الكعبة ووضع الحجر — من يضع الحجر؟ (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `kaaba-4.jpg` | `apps/athar/assets/images/scenes/kaaba-4.jpg` | 1200×560 | 15:7 | بناء الكعبة ووضع الحجر — الثوب والحجر (المكان: ثوب ممدود في وسطه حجر) | a large smooth dark stone set in an old stone wall, close view, soft light. |
| `kafala-1.jpg` | `apps/athar/assets/images/scenes/kafala-1.jpg` | 1200×560 | 15:7 | في كفالة أبي طالب — في بيت عمه (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `kafala-2.jpg` | `apps/athar/assets/images/scenes/kafala-2.jpg` | 1200×560 | 15:7 | في كفالة أبي طالب — قافلة إلى الشام (المكان: طريق في الصحراء وآثار إبل) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `kafala-3.jpg` | `apps/athar/assets/images/scenes/kafala-3.jpg` | 1200×560 | 15:7 | في كفالة أبي طالب — عند صومعة بصرى (المكان: صومعة حجرية وشجرة عند بصرى) | a modest room of mud brick with a palm-fibre mat, a water jug and an oil lamp, empty. |
| `kafala-4.jpg` | `apps/athar/assets/images/scenes/kafala-4.jpg` | 1200×560 | 15:7 | في كفالة أبي طالب — الأمين (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `khadija-1.jpg` | `apps/athar/assets/images/scenes/khadija-1.jpg` | 1200×560 | 15:7 | الزواج بخديجة — تجارة إلى الشام (المكان: طريق في الصحراء وآثار إبل) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `khadija-2.jpg` | `apps/athar/assets/images/scenes/khadija-2.jpg` | 1200×560 | 15:7 | الزواج بخديجة — الربح المبارك (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `khadija-3.jpg` | `apps/athar/assets/images/scenes/khadija-3.jpg` | 1200×560 | 15:7 | الزواج بخديجة — الخطبة (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `khadija-4.jpg` | `apps/athar/assets/images/scenes/khadija-4.jpg` | 1200×560 | 15:7 | الزواج بخديجة — بيت مبارك (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `khandaq-1.jpg` | `apps/athar/assets/images/scenes/khandaq-1.jpg` | 1200×560 | 15:7 | غزوة الخندق — حفر الخندق (المكان: خندق طويل وأكوام تراب) | a long freshly dug trench in sandy ground before date palms, digging tools lying beside it. |
| `khandaq-2.jpg` | `apps/athar/assets/images/scenes/khandaq-2.jpg` | 1200×560 | 15:7 | غزوة الخندق — الصخرة (المكان: خندق طويل وأكوام تراب) | a long freshly dug trench in sandy ground before date palms, digging tools lying beside it. |
| `khandaq-3.jpg` | `apps/athar/assets/images/scenes/khandaq-3.jpg` | 1200×560 | 15:7 | غزوة الخندق — طعام جابر (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `khandaq-4.jpg` | `apps/athar/assets/images/scenes/khandaq-4.jpg` | 1200×560 | 15:7 | غزوة الخندق — الريح (المكان: ريح قوية فوق خيام مقلوبة في الليل) | a strong desert wind sweeping sand over an empty camp at night, tent ropes straining. |
| `khaybar-1.jpg` | `apps/athar/assets/images/scenes/khaybar-1.jpg` | 1200×560 | 15:7 | فتح خيبر — الدعاء قبل خيبر (المكان: حصون حجرية بين النخيل) | ancient stone fortresses on a rocky plateau among palm groves, Khaybar oasis. |
| `khaybar-2.jpg` | `apps/athar/assets/images/scenes/khaybar-2.jpg` | 1200×560 | 15:7 | فتح خيبر — الراية (المكان: حصون حجرية بين النخيل) | ancient stone fortresses on a rocky plateau among palm groves, Khaybar oasis. |
| `khaybar-3.jpg` | `apps/athar/assets/images/scenes/khaybar-3.jpg` | 1200×560 | 15:7 | فتح خيبر — العمل في الأرض (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `khaybar-4.jpg` | `apps/athar/assets/images/scenes/khaybar-4.jpg` | 1200×560 | 15:7 | فتح خيبر — قدوم جعفر (المكان: بحر وسفينة بشراع) | a calm Red Sea shore with a small wooden sailing boat moored, no one aboard. |
| `mabath-1.jpg` | `apps/athar/assets/images/scenes/mabath-1.jpg` | 1200×560 | 15:7 | المبعث وبدء الوحي — غار حراء (المكان: جبل حراء وفي أعلاه غار) | the mouth of a small rocky mountain cave high above a valley, view over distant hills. |
| `mabath-2.jpg` | `apps/athar/assets/images/scenes/mabath-2.jpg` | 1200×560 | 15:7 | المبعث وبدء الوحي — أول ما نزل (المكان: غار في جبل ونور يخرج منه) | warm first light of dawn entering a small mountain cave from outside, rocky walls glowing. |
| `mabath-3.jpg` | `apps/athar/assets/images/scenes/mabath-3.jpg` | 1200×560 | 15:7 | المبعث وبدء الوحي — خديجة تطمئنه (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `mabath-4.jpg` | `apps/athar/assets/images/scenes/mabath-4.jpg` | 1200×560 | 15:7 | المبعث وبدء الوحي — عند الكعبة (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `mawlid-1.jpg` | `apps/athar/assets/images/scenes/mawlid-1.jpg` | 1200×560 | 15:7 | المولد والرضاعة — طفل في مكة (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `mawlid-2.jpg` | `apps/athar/assets/images/scenes/mawlid-2.jpg` | 1200×560 | 15:7 | المولد والرضاعة — حليمة تأخذه (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `mawlid-3.jpg` | `apps/athar/assets/images/scenes/mawlid-3.jpg` | 1200×560 | 15:7 | المولد والرضاعة — البركة في بني سعد (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `mawlid-4.jpg` | `apps/athar/assets/images/scenes/mawlid-4.jpg` | 1200×560 | 15:7 | المولد والرضاعة — في ظل الكعبة (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `muakha-1.jpg` | `apps/athar/assets/images/scenes/muakha-1.jpg` | 1200×560 | 15:7 | المؤاخاة والأذان — أخوان أخوان (المكان: عريش من جذوع النخل) | a simple shaded arbour of palm fronds on palm-trunk pillars, an empty early mosque courtyard. |
| `muakha-2.jpg` | `apps/athar/assets/images/scenes/muakha-2.jpg` | 1200×560 | 15:7 | المؤاخاة والأذان — كتاب المدينة (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `muakha-3.jpg` | `apps/athar/assets/images/scenes/muakha-3.jpg` | 1200×560 | 15:7 | المؤاخاة والأذان — رؤيا النداء (المكان: سطح بيت عند الفجر ونجمة) | flat mud-brick rooftops of an old Arabian town under the moon. |
| `muakha-4.jpg` | `apps/athar/assets/images/scenes/muakha-4.jpg` | 1200×560 | 15:7 | المؤاخاة والأذان — أذان بلال (المكان: سطح بيت عند الفجر ونجمة) | flat mud-brick rooftops of an old Arabian town under the moon. |
| `mutah-1.jpg` | `apps/athar/assets/images/scenes/mutah-1.jpg` | 1200×560 | 15:7 | غزوة مؤتة — الوداع بالدعاء (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `mutah-2.jpg` | `apps/athar/assets/images/scenes/mutah-2.jpg` | 1200×560 | 15:7 | غزوة مؤتة — ثلاثة أمراء (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `mutah-3.jpg` | `apps/athar/assets/images/scenes/mutah-3.jpg` | 1200×560 | 15:7 | غزوة مؤتة — خالد ينجّي الجيش (المكان: طريق في الصحراء وآثار إبل) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `mutah-4.jpg` | `apps/athar/assets/images/scenes/mutah-4.jpg` | 1200×560 | 15:7 | غزوة مؤتة — ابن جعفر (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `sabiqun-1.jpg` | `apps/athar/assets/images/scenes/sabiqun-1.jpg` | 1200×560 | 15:7 | السابقون إلى الإسلام — أول من صلّى معه (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `sabiqun-2.jpg` | `apps/athar/assets/images/scenes/sabiqun-2.jpg` | 1200×560 | 15:7 | السابقون إلى الإسلام — في شعاب مكة (المكان: شِعب بين جبال مكة) | a narrow rocky ravine between dark mountains near Makkah at night, starry sky. |
| `sabiqun-3.jpg` | `apps/athar/assets/images/scenes/sabiqun-3.jpg` | 1200×560 | 15:7 | السابقون إلى الإسلام — زيد بن حارثة (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `sabiqun-4.jpg` | `apps/athar/assets/images/scenes/sabiqun-4.jpg` | 1200×560 | 15:7 | السابقون إلى الإسلام — أبو بكر يدعو أصحابه (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `sahifa-1.jpg` | `apps/athar/assets/images/scenes/sahifa-1.jpg` | 1200×560 | 15:7 | الصحيفة والحصار في الشعب — الصحيفة الظالمة (المكان: صحيفة قديمة مطوية) | an old parchment scroll tied with a cord resting on a wooden chest, warm lamplight. |
| `sahifa-2.jpg` | `apps/athar/assets/images/scenes/sahifa-2.jpg` | 1200×560 | 15:7 | الصحيفة والحصار في الشعب — طعام في الليل (المكان: شِعب بين جبال مكة) | a narrow rocky ravine between dark mountains near Makkah at night, starry sky. |
| `sahifa-3.jpg` | `apps/athar/assets/images/scenes/sahifa-3.jpg` | 1200×560 | 15:7 | الصحيفة والحصار في الشعب — رجال ينقضونها (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `sahifa-4.jpg` | `apps/athar/assets/images/scenes/sahifa-4.jpg` | 1200×560 | 15:7 | الصحيفة والحصار في الشعب — باسمك اللهم (المكان: صحيفة قديمة مطوية) | an old parchment scroll tied with a cord resting on a wooden chest, warm lamplight. |
| `tabuk-1.jpg` | `apps/athar/assets/images/scenes/tabuk-1.jpg` | 1200×560 | 15:7 | غزوة تبوك — جيش العسرة (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `tabuk-2.jpg` | `apps/athar/assets/images/scenes/tabuk-2.jpg` | 1200×560 | 15:7 | غزوة تبوك — ما هذا بالنصف (المكان: بستان وكرمة عنب وظلها) | a walled garden with grapevines and palm trees in Taif, mountain air, soft afternoon light. |
| `tabuk-3.jpg` | `apps/athar/assets/images/scenes/tabuk-3.jpg` | 1200×560 | 15:7 | غزوة تبوك — في تبوك (المكان: خيام في البادية وغنم بعيدة الآثار) | a row of empty Bedouin tents of dark goat hair pitched in an open desert camp at dawn. |
| `tabuk-4.jpg` | `apps/athar/assets/images/scenes/tabuk-4.jpg` | 1200×560 | 15:7 | غزوة تبوك — توبة كعب (المكان: عريش من جذوع النخل) | a simple shaded arbour of palm fronds on palm-trunk pillars, an empty early mosque courtyard. |
| `taif-1.jpg` | `apps/athar/assets/images/scenes/taif-1.jpg` | 1200×560 | 15:7 | عام الحزن والطائف — عام الحزن (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `taif-2.jpg` | `apps/athar/assets/images/scenes/taif-2.jpg` | 1200×560 | 15:7 | عام الحزن والطائف — إلى الطائف (المكان: طريق في الصحراء وآثار إبل) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `taif-3.jpg` | `apps/athar/assets/images/scenes/taif-3.jpg` | 1200×560 | 15:7 | عام الحزن والطائف — في ظل الكرمة (المكان: بستان وكرمة عنب وظلها) | a walled garden with grapevines and palm trees in Taif, mountain air, soft afternoon light. |
| `taif-4.jpg` | `apps/athar/assets/images/scenes/taif-4.jpg` | 1200×560 | 15:7 | عام الحزن والطائف — قطف العنب (المكان: بستان وكرمة عنب وظلها) | a walled garden with grapevines and palm trees in Taif, mountain air, soft afternoon light. |
| `uhud-1.jpg` | `apps/athar/assets/images/scenes/uhud-1.jpg` | 1200×560 | 15:7 | غزوة أحد — الشورى (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `uhud-2.jpg` | `apps/athar/assets/images/scenes/uhud-2.jpg` | 1200×560 | 15:7 | غزوة أحد — الرماة على الجبل (المكان: جبل أحد وتلّ صغير أمامه) | a rugged granite mountain rising above a sandy plain, long shadows at sunrise. |
| `uhud-3.jpg` | `apps/athar/assets/images/scenes/uhud-3.jpg` | 1200×560 | 15:7 | غزوة أحد — حين تُرك المكان (المكان: جبل أحد وتلّ صغير أمامه) | a rugged granite mountain rising above a sandy plain, long shadows at sunrise. |
| `uhud-4.jpg` | `apps/athar/assets/images/scenes/uhud-4.jpg` | 1200×560 | 15:7 | غزوة أحد — الله أعلى وأجل (المكان: جبل أحد وتلّ صغير أمامه) | a rugged granite mountain rising above a sandy plain, long shadows at sunrise. |
| `umar-1.jpg` | `apps/athar/assets/images/scenes/umar-1.jpg` | 1200×560 | 15:7 | إسلام حمزة وعمر — حمزة ينصره (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `umar-2.jpg` | `apps/athar/assets/images/scenes/umar-2.jpg` | 1200×560 | 15:7 | إسلام حمزة وعمر — الصحيفة في بيت أخته (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `umar-3.jpg` | `apps/athar/assets/images/scenes/umar-3.jpg` | 1200×560 | 15:7 | إسلام حمزة وعمر — دعاء مستجاب (المكان: سماء ليل صافية بالنجوم فوق جبال) | a vast clear night sky full of stars over silent desert hills. |
| `umar-4.jpg` | `apps/athar/assets/images/scenes/umar-4.jpg` | 1200×560 | 15:7 | إسلام حمزة وعمر — تكبيرة الفرح (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `wada-1.jpg` | `apps/athar/assets/images/scenes/wada-1.jpg` | 1200×560 | 15:7 | حجة الوداع — إلى الحج (المكان: طريق في الصحراء وآثار إبل) | a lonely caravan track along the Red Sea coast, dunes meeting the shore at sunset. |
| `wada-2.jpg` | `apps/athar/assets/images/scenes/wada-2.jpg` | 1200×560 | 15:7 | حجة الوداع — تعلّموا الحج (المكان: الكعبة وجبال مكة) | the Kaaba in old Makkah under a deep evening sky, simple stone houses around an empty courtyard. |
| `wada-3.jpg` | `apps/athar/assets/images/scenes/wada-3.jpg` | 1200×560 | 15:7 | حجة الوداع — الخطبة (المكان: سهل عرفات وجبل الرحمة) | an open gravel plain stretching to low mountains, heat haze, pale sky. |
| `wada-4.jpg` | `apps/athar/assets/images/scenes/wada-4.jpg` | 1200×560 | 15:7 | حجة الوداع — اللهم اشهد (المكان: سهل عرفات وجبل الرحمة) | an open gravel plain stretching to low mountains, heat haze, pale sky. |
| `wafat-1.jpg` | `apps/athar/assets/images/scenes/wafat-1.jpg` | 1200×560 | 15:7 | وفاة النبي ﷺ — في البقيع (المكان: نخلة وظلها) | a grove of tall date palms with clusters of dates beside a mud-brick wall in Madinah. |
| `wafat-2.jpg` | `apps/athar/assets/images/scenes/wafat-2.jpg` | 1200×560 | 15:7 | وفاة النبي ﷺ — مروا أبا بكر (المكان: عريش من جذوع النخل) | a simple shaded arbour of palm fronds on palm-trunk pillars, an empty early mosque courtyard. |
| `wafat-3.jpg` | `apps/athar/assets/images/scenes/wafat-3.jpg` | 1200×560 | 15:7 | وفاة النبي ﷺ — الرفيق الأعلى (المكان: باب بيت في مكة ونور في نافذة) | an old wooden door of a mud-brick house in an ancient Arabian town, soft lamplight from a small window. |
| `wafat-4.jpg` | `apps/athar/assets/images/scenes/wafat-4.jpg` | 1200×560 | 15:7 | وفاة النبي ﷺ — الله حيّ لا يموت (المكان: عريش من جذوع النخل) | a simple shaded arbour of palm fronds on palm-trunk pillars, an empty early mosque courtyard. |
