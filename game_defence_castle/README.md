# دفاع از قلعه (Flutter)

## اجرا
1. `flutter create castle_defense` (یا همین پوشه را کپی کن و داخلش `flutter create .` بزن تا پوشه‌های android/ios ساخته شوند)
2. پوشه‌ی `lib/` و فایل `pubspec.yaml` را جایگزین کن
3. `flutter pub get`
4. `flutter run`

## فایل‌ها
- lib/worlds.dart       : دو دنیا × ۵۰ مرحله (مسیر، پایه‌ها، موج‌ها)
- lib/enemy_skins.dart  : ۳ دشمن + اسکین هر دنیا
- lib/defenses.dart     : ۳ دفاع + قوانین قرارگیری + ظاهر
- lib/game.dart         : موتور بازی و رسم ایزومتریک
- lib/main.dart         : منوها و صفحه بازی
- lib/progress.dart     : ذخیره ستاره‌ها
