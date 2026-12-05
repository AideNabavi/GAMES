import 'dart:ui';

/// منطق بازی روی یک صفحه‌ی تخت (plane) انجام می‌شود.
/// موقع رسم، محور Y نصف می‌شود و کاشی‌ها لوزی می‌شوند => نمای ایزومتریک.
class Iso {
  static const double yScale = 0.5;
  static const double topPad = 90; // فضای بالای نقشه برای درخت و قلعه
  static const double padX = 40;
  static const double tile = 80; // قطر افقی هر کاشی لوزی

  /// z = ارتفاع از زمین (پیکسل)
  static Offset toScreen(Offset p, [double z = 0]) =>
      Offset(p.dx + padX, p.dy * yScale + topPad - z);
}
