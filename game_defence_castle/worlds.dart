// =====================================================
//  فایل دنیاها (Worlds): ۲ دنیا × ۵۰ مرحله
//  هر مرحله با seed ثابت ساخته می‌شود (مسیر، پایه‌ها، درخت‌ها، موج‌ها)
//  یعنی هر بار که مرحله ۷ را باز کنی همان نقشه‌ی مرحله ۷ است.
// =====================================================
import 'dart:math';
import 'package:flutter/material.dart';
import 'enemy_skins.dart';
import 'iso.dart';

const int kLevelsPerWorld = 50;

/// نوع پایه‌ی ساخت (قانون قرارگیری دفاع‌ها بر اساس همین است)
enum SlotKind { grass, hill, rune }

double slotElevation(SlotKind k) {
  switch (k) {
    case SlotKind.grass:
      return 3;
    case SlotKind.hill:
      return 14;
    case SlotKind.rune:
      return 6;
  }
}

String slotName(SlotKind k) {
  switch (k) {
    case SlotKind.grass:
      return 'پایه چمنی';
    case SlotKind.hill:
      return 'تپه (+۲۰٪ برد)';
    case SlotKind.rune:
      return 'سنگ جادویی';
  }
}

class SlotData {
  final Offset pos; // مختصات صفحه‌ی منطقی
  final SlotKind kind;
  const SlotData(this.pos, this.kind);
}

class SpawnGroup {
  final EnemyKind kind;
  final int count;
  final double interval;
  final double delay;
  const SpawnGroup(this.kind, this.count, this.interval, this.delay);
}

class WaveData {
  final List<SpawnGroup> groups;
  const WaveData(this.groups);
  int get total => groups.fold(0, (a, g) => a + g.count);
}

class WorldTheme {
  final Color bg, tileA, tileB, tileSide, pathA, pathB, pathSide;
  final Color hillTop, hillSide, runeTop, runeGlow, plank;
  final Color trunk, leaf, leaf2;
  final bool snow;
  const WorldTheme({
    required this.bg,
    required this.tileA,
    required this.tileB,
    required this.tileSide,
    required this.pathA,
    required this.pathB,
    required this.pathSide,
    required this.hillTop,
    required this.hillSide,
    required this.runeTop,
    required this.runeGlow,
    required this.plank,
    required this.trunk,
    required this.leaf,
    required this.leaf2,
    required this.snow,
  });
}

class WorldData {
  final int id;
  final String name;
  final String subtitle;
  final WorldTheme theme;
  final double hpMul;
  final double speedMul;
  const WorldData(this.id, this.name, this.subtitle, this.theme, this.hpMul,
      this.speedMul);
}

final List<WorldData> kWorlds = [
  const WorldData(
    0,
    'دشت سبز',
    'شروع ماجرا؛ دشمن‌ها ساده‌ترند',
    WorldTheme(
      bg: Color(0xFF172812),
      tileA: Color(0xFF7CB342),
      tileB: Color(0xFF72A93A),
      tileSide: Color(0xFF4E7D27),
      pathA: Color(0xFFD9BC8C),
      pathB: Color(0xFFCFB07E),
      pathSide: Color(0xFFA9895A),
      hillTop: Color(0xFF9CCC65),
      hillSide: Color(0xFF8D8D83),
      runeTop: Color(0xFF7E57C2),
      runeGlow: Color(0xFFD1C4E9),
      plank: Color(0xFFB08D57),
      trunk: Color(0xFF6D4C41),
      leaf: Color(0xFF2E7D32),
      leaf2: Color(0xFF43A047),
      snow: false,
    ),
    1.0,
    1.0,
  ),
  const WorldData(
    1,
    'سرزمین یخ‌زده',
    'دشمن‌ها قوی‌تر و تندتر',
    WorldTheme(
      bg: Color(0xFF0B1826),
      tileA: Color(0xFFE6F2FC),
      tileB: Color(0xFFD7E8F7),
      tileSide: Color(0xFF8FADC8),
      pathA: Color(0xFF9FA8B5),
      pathB: Color(0xFF939CAA),
      pathSide: Color(0xFF6B7482),
      hillTop: Color(0xFFCFD8DC),
      hillSide: Color(0xFF607D8B),
      runeTop: Color(0xFF29B6F6),
      runeGlow: Color(0xFFB3E5FC),
      plank: Color(0xFF8D6E63),
      trunk: Color(0xFF5D4037),
      leaf: Color(0xFF2E6B52),
      leaf2: Color(0xFF3E8A6B),
      snow: true,
    ),
    1.5,
    1.1,
  ),
];

class LevelData {
  final WorldData world;
  final int level; // 1..50
  final double mapW, mapH;
  final List<Offset> path;
  final List<double> cum;
  final List<SlotData> slots;
  final List<Offset> trees;
  final List<WaveData> waves;
  final int startGold, lives;
  final double hpMul, rewardMul;
  final int seed;

  LevelData._(
      this.world,
      this.level,
      this.mapW,
      this.mapH,
      this.path,
      this.cum,
      this.slots,
      this.trees,
      this.waves,
      this.startGold,
      this.lives,
      this.hpMul,
      this.rewardMul,
      this.seed);

  double get pathLength => cum.last;

  Offset pointAt(double d) {
    if (d <= 0) return path.first;
    if (d >= cum.last) return path.last;
    int i = 1;
    while (i < cum.length - 1 && cum[i] < d) {
      i++;
    }
    final t = (d - cum[i - 1]) / (cum[i] - cum[i - 1]);
    return Offset.lerp(path[i - 1], path[i], t)!;
  }

  Offset dirAt(double d) {
    int i = 1;
    while (i < cum.length - 1 && cum[i] < d) {
      i++;
    }
    return path[i] - path[i - 1];
  }

  static double distToPath(List<Offset> path, Offset p) {
    double best = double.infinity;
    for (int i = 1; i < path.length; i++) {
      final a = path[i - 1], b = path[i];
      final ab = b - a;
      final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
      double t = len2 == 0
          ? 0.0
          : ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2;
      t = t.clamp(0.0, 1.0).toDouble();
      final proj = a + ab * t;
      best = min(best, (p - proj).distance);
    }
    return best;
  }

  // ------------------------------------------------------------------
  static LevelData build(WorldData w, int level) {
    final seed = w.id * 7919 + level * 104729 + 13;
    final r = Random(seed);
    final mapW = 2200.0 + level * 10;
    const mapH = 680.0;

    // ---- مسیر کج‌وکوله (زیگزاگ بالا/پایین) ----
    final turns = 4 + level ~/ 12; // ۴ تا ۸ پیچ
    bool top = r.nextBool();
    double yOf(bool t) => t
        ? mapH * (0.18 + r.nextDouble() * 0.12)
        : mapH * (0.70 + r.nextDouble() * 0.12);
    double y = yOf(top);
    final path = <Offset>[Offset(20, y)];
    for (int i = 1; i <= turns; i++) {
      final x = 160 + (mapW - 400) * i / (turns + 1) + (r.nextDouble() - .5) * 40;
      path.add(Offset(x, y));
      top = !top;
      y = yOf(top);
      path.add(Offset(x, y));
    }
    path.add(Offset(mapW - 110, y));

    final cum = <double>[0];
    for (int i = 1; i < path.length; i++) {
      cum.add(cum.last + (path[i] - path[i - 1]).distance);
    }

    // ---- پایه‌های ساخت ----
    final cands = <Offset>[];
    final cols = (mapW / Iso.tile).ceil() + 1;
    final rows = (mapH / (Iso.tile / 2)).ceil();
    for (int j = 0; j < rows; j++) {
      for (int i = 0; i < cols; i++) {
        final p = Offset(i * Iso.tile + (j.isOdd ? Iso.tile / 2 : 0),
            j * Iso.tile / 2);
        if (p.dx < 60 || p.dx > mapW - 60 || p.dy < 30 || p.dy > mapH - 20) {
          continue;
        }
        if ((p - path.first).distance < 170 || (p - path.last).distance < 190) {
          continue;
        }
        final d = distToPath(path, p);
        if (d >= 75 && d <= 135) cands.add(p);
      }
    }
    cands.shuffle(r);
    final maxSlots = 18 + level ~/ 5;
    final picked = <Offset>[];
    for (final c in cands) {
      if (picked.length >= maxSlots) break;
      if (picked.every((s) => (s - c).distance >= 130)) picked.add(c);
    }
    // الگوی ثابت نوع پایه‌ها: نصف چمنی، ربع تپه، ربع سنگ جادویی
    const pattern = [
      SlotKind.grass,
      SlotKind.hill,
      SlotKind.grass,
      SlotKind.rune,
      SlotKind.grass,
      SlotKind.hill,
      SlotKind.rune,
      SlotKind.grass,
    ];
    final slots = <SlotData>[];
    for (int i = 0; i < picked.length; i++) {
      slots.add(SlotData(picked[i], pattern[i % pattern.length]));
    }

    // ---- درخت‌ها ----
    final trees = <Offset>[];
    int guard = 0;
    while (trees.length < 80 && guard < 2000) {
      guard++;
      final p = Offset(r.nextDouble() * mapW, 20 + r.nextDouble() * (mapH - 30));
      if (distToPath(path, p) < 80) continue;
      if (slots.any((s) => (s.pos - p).distance < 70)) continue;
      trees.add(p);
    }

    return LevelData._(
      w,
      level,
      mapW,
      mapH,
      path,
      cum,
      slots,
      trees,
      _waves(w, level),
      140 + level * 8 + w.id * 40,
      20,
      (1 + (level - 1) * 0.11) * w.hpMul,
      1 + (level - 1) * 0.05,
      seed,
    );
  }

  static List<WaveData> _waves(WorldData w, int level) {
    final n = 3 + level ~/ 10 + w.id;
    final out = <WaveData>[];
    for (int k = 0; k < n; k++) {
      final base = 5 + level * 0.45 + k * 2.2;
      final groups = <SpawnGroup>[];
      final goblins = (base * 0.65).round();
      groups.add(SpawnGroup(EnemyKind.goblin, goblins, 0.9, 0));
      if (level >= 3 || k >= 2) {
        final orcs = max(1, (base * 0.35 * (0.6 + k * 0.15)).round());
        groups.add(SpawnGroup(EnemyKind.orc, orcs, 1.4, goblins * 0.9 + 2));
      }
      if ((level >= 5 && k >= 1) || (w.id == 1 && level >= 3 && k >= 1)) {
        final golems = 1 + level ~/ 12 + k ~/ 2 + w.id;
        groups.add(SpawnGroup(EnemyKind.golem, golems, 3.0, 6));
      }
      out.add(WaveData(groups));
    }
    return out;
  }
}
