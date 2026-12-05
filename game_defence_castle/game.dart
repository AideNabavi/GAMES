// =====================================================
//  موتور بازی + رسم ایزومتریک
//  منطق روی صفحه‌ی تخت (plane) است؛ فقط موقع رسم به ایزومتریک تبدیل می‌شود.
// =====================================================
import 'dart:math';
import 'package:flutter/material.dart';
import 'defenses.dart';
import 'enemy_skins.dart';
import 'iso.dart';
import 'terrain.dart';
import 'worlds.dart';

class Enemy {
  final EnemyKind kind;
  final double maxHp;
  double hp;
  double dist = 0;
  double slowT = 0, slowF = 0, hit = 0, anim;
  bool dead = false, faceLeft = false;
  Offset pos;
  Enemy(this.kind, this.maxHp, this.pos, this.anim) : hp = maxHp;
}

class Tower {
  final int slotIndex;
  final SlotData slot;
  final DefenseKind kind;
  int lvl = 0;
  double cd = 0.3, aim = 0, recoil = 0;
  int invested;
  Tower(this.slotIndex, this.slot, this.kind, this.invested);
}

class Projectile {
  final DefenseKind kind;
  Offset pos;
  double z;
  final double startZ;
  final Enemy target;
  Offset last;
  final double speed, damage, splash, slow, totalDist;
  final DamageType type;
  bool done = false;
  Projectile({
    required this.kind,
    required this.pos,
    required this.z,
    required this.target,
    required this.speed,
    required this.damage,
    required this.splash,
    required this.slow,
    required this.totalDist,
    required this.type,
  })  : startZ = z,
        last = target.pos;
}

class Fx {
  Offset pos;
  double z, vz;
  Offset vel;
  double life;
  final double maxLife, size, maxR;
  final Color color;
  final bool ring;
  Fx(this.pos, this.z, this.vz, this.vel, this.life, this.color, this.size,
      {this.ring = false, this.maxR = 0})
      : maxLife = life;
}

class _Spawn {
  final double t;
  final EnemyKind kind;
  _Spawn(this.t, this.kind);
}

class GameEngine extends ChangeNotifier {
  final LevelData level;
  final TerrainCache terrain; // زمین کش‌شده (از بوت‌لودر)
  final Random _rnd = Random();

  late int gold;
  late int lives;
  int waveIndex = 0; // تعداد موج‌های شروع‌شده
  bool waveActive = false;
  double _waveTime = 0;
  List<_Spawn> _queue = [];

  final List<Enemy> enemies = [];
  final List<Tower> towers = [];
  final Map<int, Tower> towerAt = {};
  final List<Projectile> projectiles = [];
  final List<Fx> fx = [];

  bool won = false, lost = false;
  int stars = 0;
  int speed = 1;
  int selected = -1;
  double time = 0;

  double cameraX = 0;
  Size viewport = Size.zero;

  GameEngine(this.level, this.terrain) {
    gold = level.startGold;
    lives = level.lives;
  }

  // ---------- دوربین ----------
  double get worldW => level.mapW + 80;
  double get worldH => level.mapH * Iso.yScale + Iso.topPad + 40;
  double get scale => viewport.height <= 0 ? 1 : viewport.height / worldH;
  double get maxScroll => max(0, worldW * scale - viewport.width);

  void setViewport(Size s) {
    viewport = s;
    cameraX = cameraX.clamp(0.0, maxScroll).toDouble();
  }

  void pan(double dx) {
    cameraX = (cameraX - dx).clamp(0.0, maxScroll).toDouble();
    notifyListeners();
  }

  // ---------- موج‌ها ----------
  void startNextWave() {
    if (waveActive || waveIndex >= level.waves.length || won || lost) return;
    final wd = level.waves[waveIndex];
    final q = <_Spawn>[];
    for (final g in wd.groups) {
      for (int i = 0; i < g.count; i++) {
        q.add(_Spawn(g.delay + i * g.interval, g.kind));
      }
    }
    q.sort((a, b) => a.t.compareTo(b.t));
    _queue = q;
    _waveTime = 0;
    waveActive = true;
    waveIndex++;
    notifyListeners();
  }

  // ---------- به‌روزرسانی ----------
void update(double dtRaw) {
  if (won || lost) return;
  final dt = min(dtRaw, 0.05);
  for (int i = 0; i < speed; i++) {
    _step(dt);
    if (won || lost) break;
  }
  notifyListeners();
}
  void _step(double dt) {
    time += dt;

    if (waveActive) {
      _waveTime += dt;
      while (_queue.isNotEmpty && _queue.first.t <= _waveTime) {
        _spawn(_queue.removeAt(0).kind);
      }
    }

    // دشمن‌ها
    for (final e in enemies) {
      if (e.dead) continue;
      final st = kEnemyStats[e.kind]!;
      e.anim += dt;
      if (e.hit > 0) e.hit = max(0, e.hit - dt * 4);
      double sp = st.speed * level.world.speedMul;
      if (e.slowT > 0) {
        e.slowT -= dt;
        sp *= (1 - e.slowF);
        if (e.slowT <= 0) e.slowF = 0;
      }
      e.dist += sp * dt;
      if (e.dist >= level.pathLength) {
        lives -= st.leak;
        e.dead = true;
        _burst(level.path.last, 8, const Color(0xFFFF5252));
      } else {
        e.pos = level.pointAt(e.dist);
        e.faceLeft = level.dirAt(e.dist).dx < 0;
      }
    }

    // برج‌ها
    for (final t in towers) {
      final spec = kDefenses[t.kind]!;
      final lv = spec.levels[t.lvl];
      t.cd -= dt;
      if (t.recoil > 0) t.recoil = max(0, t.recoil - dt * 4);
      final range = towerRange(t);
      Enemy? best;
      for (final e in enemies) {
        if (e.dead) continue;
        if ((e.pos - t.slot.pos).distance <= range) {
          if (best == null || e.dist > best.dist) best = e;
        }
      }
      if (best != null) {
        final d = best.pos - t.slot.pos;
        t.aim = atan2(d.dy, d.dx);
        if (t.cd <= 0) {
          _fire(t, spec, lv, best);
          t.cd = lv.cooldown;
        }
      }
    }

    // پرتابه‌ها
    for (final p in projectiles) {
      if (!p.target.dead) p.last = p.target.pos;
      final d = p.last - p.pos;
      final dist = d.distance;
      final step = p.speed * dt;
      if (dist <= step + 3) {
        _impact(p);
        p.done = true;
        continue;
      }
      p.pos += d / dist * step;
      final frac = (dist / p.totalDist).clamp(0.0, 1.0).toDouble();
      p.z = 16 +
          (p.startZ - 16) * frac +
          (p.kind == DefenseKind.cannon ? sin((1 - frac) * pi) * 26 : 0);
    }

    // افکت‌ها
    for (final f in fx) {
      f.life -= dt;
      f.pos += f.vel * dt;
      f.z = max(0, f.z + f.vz * dt);
      f.vz -= 300 * dt;
    }

    enemies.removeWhere((e) => e.dead);
    projectiles.removeWhere((p) => p.done);
    fx.removeWhere((f) => f.life <= 0);

    if (lives <= 0) {
      lives = 0;
      lost = true;
      return;
    }
    if (waveActive && _queue.isEmpty && enemies.isEmpty) {
      waveActive = false;
      gold += 25 + waveIndex * 5; // جایزه‌ی پایان موج
      if (waveIndex >= level.waves.length) {
        won = true;
        stars = lives >= level.lives * 0.8
            ? 3
            : (lives >= level.lives * 0.4 ? 2 : 1);
      }
    }
  }

  void _spawn(EnemyKind k) {
    final st = kEnemyStats[k]!;
    enemies.add(Enemy(k, st.hp * level.hpMul, level.path.first,
        _rnd.nextDouble() * 6));
  }

  double towerRange(Tower t) {
    final base = kDefenses[t.kind]!.levels[t.lvl].range;
    return base * (t.slot.kind == SlotKind.hill ? 1.2 : 1.0);
  }

  void _fire(Tower t, DefenseSpec spec, DefenseLevel lv, Enemy target) {
    final p0 = t.slot.pos;
    final z = spec.muzzleZ + t.lvl * 3 + slotElevation(t.slot.kind);
    projectiles.add(Projectile(
      kind: t.kind,
      pos: p0,
      z: z,
      target: target,
      speed: spec.projSpeed,
      damage: lv.damage,
      splash: lv.splash,
      slow: lv.slow,
      totalDist: max(1, (target.pos - p0).distance),
      type: spec.type,
    ));
    t.recoil = 1;
  }

  void _impact(Projectile p) {
    switch (p.kind) {
      case DefenseKind.archer:
        _hurt(p.target, p.damage, p.type);
        _burst(p.last, 3, const Color(0xFFFFF59D));
        break;
      case DefenseKind.cannon:
        for (final e in enemies) {
          if (e.dead) continue;
          final d = (e.pos - p.last).distance;
          if (d <= p.splash) {
            _hurt(e, p.damage * (1 - 0.5 * d / p.splash), p.type);
          }
        }
        fx.add(Fx(p.last, 0, 0, Offset.zero, 0.35, const Color(0xFFFF9800), 0,
            ring: true, maxR: p.splash));
        _burst(p.last, 10, const Color(0xFFFF9800));
        break;
      case DefenseKind.mage:
        if (!p.target.dead) {
          _hurt(p.target, p.damage, p.type);
          final e = p.target;
          e.slowF = e.slowT > 0 ? max(e.slowF, p.slow) : p.slow;
          e.slowT = 1.8;
        }
        _burst(p.last, 6, const Color(0xFF80D8FF));
        break;
    }
  }

  void _hurt(Enemy e, double dmg, DamageType type) {
    if (e.dead) return;
    final st = kEnemyStats[e.kind]!;
    final d = type == DamageType.magic ? dmg : dmg * (1 - st.armor);
    e.hp -= d;
    e.hit = 1;
    if (e.hp <= 0) {
      e.dead = true;
      gold += (st.reward * level.rewardMul).round();
      _burst(e.pos, 9, const Color(0xFFFFD54F));
    }
  }

  void _burst(Offset pos, int n, Color color) {
    for (int i = 0; i < n; i++) {
      final a = _rnd.nextDouble() * 2 * pi;
      final v = 20 + _rnd.nextDouble() * 50;
      fx.add(Fx(pos, 14, 70 + _rnd.nextDouble() * 90,
          Offset(cos(a) * v, sin(a) * v), 0.5, color, 2.5));
    }
  }

  // ---------- تعامل بازیکن ----------
  void tap(Offset local) {
    final s = scale;
    final w = Offset((local.dx + cameraX) / s, local.dy / s);
    int best = -1;
    double bd = 1e9;
    for (int i = 0; i < level.slots.length; i++) {
      final sl = level.slots[i];
      final sp = Iso.toScreen(
          sl.pos, slotElevation(sl.kind) + (towerAt.containsKey(i) ? 18 : 0));
      final dx = (w.dx - sp.dx) / 46, dy = (w.dy - sp.dy) / 34;
      final d = dx * dx + dy * dy;
      if (d < 1 && d < bd) {
        bd = d;
        best = i;
      }
    }
    selected = (best == selected) ? -1 : best;
    notifyListeners();
  }

  void deselect() {
    selected = -1;
    notifyListeners();
  }

  /// null یعنی می‌شود ساخت؛ در غیر این صورت دلیل
  String? whyNot(DefenseKind k, int slotIndex) {
    final spec = kDefenses[k]!;
    final slot = level.slots[slotIndex];
    if (!spec.allowed.contains(slot.kind)) return 'اینجا مجاز نیست';
    if (towers.where((t) => t.kind == k).length >= spec.maxCount) {
      return 'سقف ${spec.maxCount} عدد';
    }
    if (gold < spec.levels[0].cost) return 'طلا کم است';
    return null;
  }

  void build(DefenseKind k, int slotIndex) {
    if (whyNot(k, slotIndex) != null || towerAt.containsKey(slotIndex)) return;
    final cost = kDefenses[k]!.levels[0].cost;
    gold -= cost;
    final t = Tower(slotIndex, level.slots[slotIndex], k, cost);
    towers.add(t);
    towerAt[slotIndex] = t;
    notifyListeners();
  }

  int? upgradeCost(Tower t) =>
      t.lvl >= 2 ? null : kDefenses[t.kind]!.levels[t.lvl + 1].cost;

  void upgrade(Tower t) {
    final c = upgradeCost(t);
    if (c == null || gold < c) return;
    gold -= c;
    t.invested += c;
    t.lvl++;
    notifyListeners();
  }

  int sellValue(Tower t) => (t.invested * 0.6).round();

  void sell(Tower t) {
    gold += sellValue(t);
    towers.remove(t);
    towerAt.remove(t.slotIndex);
    selected = -1;
    notifyListeners();
  }

  void setSpeed(int s) {
    speed = s;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}

// =====================================================
//  رسم
// =====================================================
class _Item {
  final double y;
  final VoidCallback draw;
  _Item(this.y, this.draw);
}

class GamePainter extends CustomPainter {
  final GameEngine g;
  GamePainter(this.g) : super(repaint: g);

  @override
  void paint(Canvas canvas, Size size) {
    final lv = g.level;
    final th = lv.world.theme;
    canvas.drawRect(Offset.zero & size, Paint()..color = th.bg);
    final s = g.scale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(-g.cameraX, 0);
    canvas.scale(s);

    final viewL = g.cameraX / s - 4;
    final viewR = (g.cameraX + size.width) / s + 4;

    g.terrain.paint(canvas, viewL, viewR);
    g.terrain.paintBird(canvas, g.time, viewL, viewR);
    // اشیاء مرتب‌شده بر اساس عمق

    // انتخاب + برد
    if (g.selected >= 0) {
      final sl = lv.slots[g.selected];
      final sc = Iso.toScreen(sl.pos, slotElevation(sl.kind));
      final pulse = 0.6 + 0.4 * sin(g.time * 6);
      canvas.drawOval(
          Rect.fromCenter(center: sc, width: 74, height: 37),
          Paint()
            ..color = Colors.white.withAlpha((120 + 100 * pulse).round())
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
      final t = g.towerAt[g.selected];
      if (t != null) {
        final r = g.towerRange(t);
        final rc = Iso.toScreen(sl.pos);
        canvas.drawOval(Rect.fromCenter(center: rc, width: r * 2, height: r),
            Paint()..color = const Color(0x22FFFFFF));
        canvas.drawOval(
            Rect.fromCenter(center: rc, width: r * 2, height: r),
            Paint()
              ..color = const Color(0x88FFFFFF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
    }

    // اشیاء مرتب‌شده بر اساس عمق
    final cullL = g.cameraX / s - 90, cullR = (g.cameraX + size.width) / s + 90;
    final items = <_Item>[];

    for (final t in g.towers) {
      final sp = Iso.toScreen(t.slot.pos, slotElevation(t.slot.kind));
      if (sp.dx < cullL || sp.dx > cullR) continue;
      items.add(_Item(t.slot.pos.dy, () => DefensePainter.paint(canvas, sp, t.kind, t.lvl,
          t: g.time, aim: t.aim, recoil: t.recoil)));
    }
    for (final e in g.enemies) {
      final sp = Iso.toScreen(e.pos);
      if (sp.dx < cullL || sp.dx > cullR) continue;
      items.add(_Item(e.pos.dy, () {
        EnemySkins.paint(canvas, sp, e.kind, lv.world.id,
            t: e.anim,
            faceLeft: e.faceLeft,
            hpFrac: e.hp / e.maxHp,
            slowed: e.slowT > 0,
            hit: e.hit);
      }));
    }
    for (final p in g.projectiles) {
      final sp = Iso.toScreen(p.pos, p.z);
      if (sp.dx < cullL || sp.dx > cullR) continue;
      items.add(_Item(p.pos.dy + 40, () => _projectile(canvas, p, sp)));
    }

    items.sort((a, b) => a.y.compareTo(b.y));
    for (final it in items) {
      it.draw();
    }

    // افکت‌ها
    for (final f in g.fx) {
      final k = (f.life / f.maxLife).clamp(0.0, 1.0).toDouble();
      if (f.ring) {
        final r = f.maxR * (1 - k);
        final c = Iso.toScreen(f.pos);
        canvas.drawOval(
            Rect.fromCenter(center: c, width: r * 2, height: r),
            Paint()
              ..color = f.color.withAlpha((200 * k).round())
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3);
      } else {
        canvas.drawCircle(Iso.toScreen(f.pos, f.z), f.size,
            Paint()..color = f.color.withAlpha((255 * k).round()));
      }
    }
    canvas.restore();

    _minimap(canvas, size, s);
  }

  void _projectile(Canvas c, Projectile p, Offset sp) {
    final ground = Iso.toScreen(p.pos);
    c.drawOval(Rect.fromCenter(center: ground, width: 8, height: 4),
        Paint()..color = const Color(0x44000000));
    switch (p.kind) {
      case DefenseKind.archer:
        final d = p.last - p.pos;
        final dir = Offset(d.dx, d.dy * 0.5);
        final n = dir.distance == 0 ? const Offset(1, 0) : dir / dir.distance;
        c.drawLine(
            sp,
            sp - n * 11,
            Paint()
              ..color = const Color(0xFFFFF8E1)
              ..strokeWidth = 2
              ..strokeCap = StrokeCap.round);
        break;
      case DefenseKind.cannon:
        c.drawCircle(sp, 5, Paint()..color = const Color(0xFF212121));
        c.drawCircle(sp.translate(-1.5, -1.5), 1.6, Paint()..color = Colors.white54);
        break;
      case DefenseKind.mage:
        c.drawCircle(sp, 8, Paint()..color = const Color(0x5580D8FF));
        c.drawCircle(sp, 4, Paint()..color = const Color(0xFFE1F5FE));
        break;
    }
  }

  void _minimap(Canvas c, Size size, double s) {
    final lv = g.level;
    const mw = 170.0, mh = 18.0, left = 12.0;
    final top = size.height - mh - 12;
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(left - 3, top - 3, mw + 6, mh + 6), const Radius.circular(6)),
        Paint()..color = const Color(0x99000000));
    Offset m(Offset p) => Offset(left + p.dx / lv.mapW * mw, top + p.dy / lv.mapH * mh);
    final path = Path()..moveTo(m(lv.path.first).dx, m(lv.path.first).dy);
    for (final p in lv.path.skip(1)) {
      path.lineTo(m(p).dx, m(p).dy);
    }
    c.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFD9BC8C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    for (final sl in lv.slots) {
      c.drawCircle(m(sl.pos), 1.5,
          Paint()..color = g.towerAt.containsKey(lv.slots.indexOf(sl)) ? Colors.lightGreenAccent : Colors.white38);
    }
    for (final e in g.enemies) {
      c.drawCircle(m(e.pos), 2, Paint()..color = Colors.redAccent);
    }
    final vl = left + (g.cameraX / s) / g.worldW * mw;
    final vw = size.width / s / g.worldW * mw;
    c.drawRect(
        Rect.fromLTWH(vl, top, min(vw, mw), mh),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant GamePainter old) => true;
}
