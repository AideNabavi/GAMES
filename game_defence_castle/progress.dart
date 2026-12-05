import 'package:shared_preferences/shared_preferences.dart';
import 'worlds.dart';

/// ذخیره‌ی ستاره‌ها و قفل مرحله‌ها
class Progress {
  static late SharedPreferences _p;
  static bool cheat = false; // حالت تست: همه‌چیز باز

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    cheat = _p.getBool('cheat') ?? false;
  }

  static Future<void> setCheat(bool v) async {
    cheat = v;
    await _p.setBool('cheat', v);
  }

  static int stars(int w, int l) => _p.getInt('s_${w}_$l') ?? 0;

  static Future<void> setStars(int w, int l, int s) async {
    if (s > stars(w, l)) await _p.setInt('s_${w}_$l', s);
  }

  static int completed(int w) {
    int n = 0;
    for (int l = 1; l <= kLevelsPerWorld; l++) {
      if (stars(w, l) > 0) n++;
    }
    return n;
  }

  static int totalStars(int w) {
    int n = 0;
    for (int l = 1; l <= kLevelsPerWorld; l++) {
      n += stars(w, l);
    }
    return n;
  }

  /// دنیای بعدی با رد کردن ۱۰ مرحله از دنیای قبل باز می‌شود
  static bool worldUnlocked(int w) {
    if (cheat || w == 0) return true;
    return completed(w - 1) >= 10;
  }

  static bool levelUnlocked(int w, int l) {
    if (cheat) return true;
    if (!worldUnlocked(w)) return false;
    return l == 1 || stars(w, l - 1) > 0;
  }
}
