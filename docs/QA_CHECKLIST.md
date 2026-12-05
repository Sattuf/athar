# QA & review checklist

## 1. Depiction (every image, animation, icon — blocking)
- [ ] No human, prophet, companion, or member of the Prophet's household — no face, body, shadow, silhouette, hand, foot, distant figure, crowd
- [ ] No rider on any animal; the Prophet's mount is never drawn in a scene
- [ ] No invented writing on objects (fake Arabic letters)
- [ ] The guide «سَهْم» does not appear inside a story scene
- [ ] Sharia reviewer approved (status in the PR)

## 2. Content
- [ ] Every item: layer + ref (vol/page) + verbatim quote that matches the page
- [ ] ﷺ / رضي الله عنه rules; no honorific for those who did not accept Islam
- [ ] Qur'an: Mushaf font, ﴿ ﴾, sūra + āya
- [ ] Kids text: from approved scene texts only; excluded items not shown
- [ ] `aqwal` shown as a calm note, never as an error

## 3. Accessibility
- [ ] Contrast test passes; no colour-only meaning (layer badges have icon + text + border)
- [ ] Touch targets 44 / 56 / 64
- [ ] Every interactive element has a Semantics label in Arabic
- [ ] Works at 360 px and with text scale 1.3
- [ ] Reduce motion: no movement other than 150 ms fades
- [ ] RTL: directional icons mirrored; numbers/refs LTR inside RTL

## 4. Data
- [ ] No content text written to the user DB
- [ ] Pack swap verified (size + sha256) and atomic; old pack kept on failure
- [ ] Missing content id → «غير متوفر», no crash
- [ ] Migration test added for any user-DB change

## 5. Kids & privacy
- [ ] No network calls from kids' routes (test with network disabled)
- [ ] Parent gate in front of every parent route
- [ ] No analytics, ads or tracking dependency added

## 6. Usability targets (before release)
- [ ] 5 children aged 7 finish the story + one game alone in < 10 min
- [ ] 5 adults reach a source page from any item in 2 taps
- [ ] 5 parents read the dashboard summary correctly in < 5 s
