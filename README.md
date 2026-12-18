# منبه الذكر

تطبيق iPhone يذكّرك بالذكر باهتزاز متنوّع، ضمن وقت تختاره، مع أذكار الصباح.

- SwiftUI، iOS 16+، المعرّف `com.az199a.dhikr`.
- يُبنى ويُرفع إلى TestFlight تلقائياً عبر GitHub Actions عند كل دفع إلى `main` (`.github/workflows/testflight.yml`).
- أسرار المستودع المطلوبة: `ASC_KEY_ID`، `ASC_ISSUER_ID`، `ASC_KEY_P8` (مفتاح App Store Connect API بصلاحية App Manager).
- بدون الأسرار يُبنى التطبيق فقط للتأكد أنه يُترجم.

الخطوط: IBM Plex Sans Arabic وAmiri Quran (رخصة OFL)، تُنزَّل أثناء البناء.
