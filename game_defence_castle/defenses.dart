// =====================================================
//  فایل دفاع‌ها (برج‌ها): ۳ مدل + قوانین قرارگیری + ظاهر
//
//  قوانین قرارگیری:
//   • کماندار : روی هر پایه‌ای
//   • توپچی   : فقط روی پایه‌ی چمنی (سنگین است، روی تپه/سنگ جادویی نمی‌رود)
//   • جادوگر  : فقط روی سنگ جادویی یا تپه
//   • هر برجی روی تپه ۲۰٪ برد بیشتر می‌گیرد
//   • سقف تعداد هر نوع برج در هر مرحله محدود است
// =====================================================
import 'dart:math';
import 'package:flutter/material.dart';
import 'draw_utils.dart';
import 'worlds.dart' show SlotKind;

enum DefenseKind { archer, cannon, mage }

enum DamageType { physical, magic }

class DefenseLevel {
  final int cost; // هزینه‌ی خرید (سطح ۱) یا ارتقا به این سطح
  final double damage, range, cooldown, splash, slow;
  const DefenseLevel(this.cost, this.damage, this.range, this.cooldown,
      {this.splash = 0, this.slow = 0});
}

class DefenseSpec {
  final DefenseKind kind;
  final String name, desc, rule;
  final DamageType type;
  final Set<SlotKind> allowed;
  final int maxCount;
  final double projSpeed, muzzleZ;
  final Color color;
  final List<DefenseLevel> levels;
  const DefenseSpec({
    required this.kind,
    required this.name,
    required this.desc,
    required this.rule,
    required this.type,
    required this.allowed,
    required this.maxCount,
    required this.projSpeed,
    required this.muzzleZ,
    required this.color,
    required this.levels,
  });
}

final Map<DefenseKind, DefenseSpec> kDefenses = {
  DefenseKind.archer: const DefenseSpec(
    kind: DefenseKind.archer,
    name: 'کماندار',
    desc: 'تیر سریع، آسیب فیزیکی',
    rule: 'روی هر پایه‌ای',
    type: DamageType.physical,
    allowed: {SlotKind.grass, SlotKind.hill, SlotKind.rune},
    maxCount: 99,
    projSpeed: 520,
    muzzleZ: 44,
    color: Color(0xFFA1783F),
    levels: [
      DefenseLevel(70, 14, 200, 0.55),
      DefenseLevel(90, 24, 215, 0.50),
      DefenseLevel(130, 40, 235, 0.42),
    ],
  ),
  DefenseKind.cannon: const DefenseSpec(
    kind: DefenseKind.cannon,
    name: 'توپچی',
    desc: 'آسیب منطقه‌ای، کند',
    rule: 'فقط پایه چمنی',
    type: DamageType.physical,
    allowed: {SlotKind.grass},
    maxCount: 6,
    projSpeed: 330,
    muzzleZ: 26,
    color: Color(0xFF546E7A),
    levels: [
      DefenseLevel(110, 40, 165, 1.7, splash: 70),
      DefenseLevel(140, 70, 175, 1.55, splash: 80),
      DefenseLevel(200, 115, 190, 1.4, splash: 90),
    ],
  ),
  DefenseKind.mage: const DefenseSpec(
    kind: DefenseKind.mage,
    name: 'جادوگر',
    desc: 'جادو (زره را رد می‌کند) + کندکننده',
    rule: 'سنگ جادویی یا تپه',
    type: DamageType.magic,
    allowed: {SlotKind.rune, SlotKind.hill},
    maxCount: 5,
    projSpeed: 420,
    muzzleZ: 58,
    color: Color(0xFF7E57C2),
    levels: [
      DefenseLevel(120, 22, 185, 1.0, slow: 0.45),
      DefenseLevel(150, 36, 195, 0.9, slow: 0.55),
      DefenseLevel(210, 58, 210, 0.8, slow: 0.65),
    ],
  ),
};

class DefensePainter {
  /// [base] = نقطه‌ی روی زمین (بالای پایه‌ی ساخت)
  static void paint(Canvas c, Offset base, DefenseKind k, int lvl,
      {double t = 0, double aim = 0, double recoil = 0}) {
    final dir = Offset(cos(aim), sin(aim) * 0.5);
    switch (k) {
      case DefenseKind.archer:
        _archer(c, base, lvl, dir, recoil);
        break;
      case DefenseKind.cannon:
        _cannon(c, base, lvl, dir, recoil);
        break;
      case DefenseKind.mage:
        _mage(c, base, lvl, t);
        break;
    }
    // نقطه‌های سطح
    for (int i = 0; i <= lvl; i++) {
      c.drawCircle(base.translate((i - lvl / 2) * 8, 16), 2.6,
          Paint()..color = const Color(0xFFFFD54F));
    }
  }

  static void _archer(Canvas c, Offset base, int lvl, Offset dir, double rc) {
    drawCube(c, base, 40, 8, const Color(0xFF9E9E9E));
    final h = 22.0 + lvl * 5;
    final b2 = base.translate(0, -8);
    drawCube(c, b2, 28, h, const Color(0xFFA1783F));
    final p = b2.translate(0, -h); // مرکز سکو
    if (lvl >= 1) {
      for (final o in const [Offset(0, -7), Offset(-14, 0), Offset(14, 0)]) {
        drawCube(c, p.translate(o.dx, o.dy), 8, 6, const Color(0xFFB0B0B0));
      }
    }
    // کماندار
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: p.translate(0, -7), width: 8, height: 12),
            const Radius.circular(3)),
        Paint()..color = const Color(0xFF2E7D32));
    c.drawCircle(p.translate(0, -17), 4.5, Paint()..color = const Color(0xFFFFCCBC));
    c.drawArc(Rect.fromCircle(center: p.translate(0, -18), radius: 5), pi, pi,
        true, Paint()..color = const Color(0xFF1B5E20));
    // کمان
    final bowC = p.translate(0, -9) + dir * (9 - rc * 3);
    final perp = Offset(-dir.dy, dir.dx);
    final pn = perp.distance == 0 ? const Offset(0, 1) : perp / perp.distance;
    c.drawLine(
        bowC + pn * 7,
        bowC - pn * 7,
        Paint()
          ..color = const Color(0xFF5D4037)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round);
    if (lvl >= 2) {
      c.drawLine(
          p.translate(14, 0),
          p.translate(14, -22),
          Paint()
            ..color = const Color(0xFF5D4037)
            ..strokeWidth = 2);
      c.drawPath(
          Path()
            ..moveTo(p.dx + 14, p.dy - 22)
            ..lineTo(p.dx + 25, p.dy - 18)
            ..lineTo(p.dx + 14, p.dy - 13)
            ..close(),
          Paint()..color = const Color(0xFFE53935));
    }
    if (lvl >= 1) {
      drawCube(c, p.translate(0, 7), 8, 6, const Color(0xFFB0B0B0));
    }
  }

  static void _cannon(Canvas c, Offset base, int lvl, Offset dir, double rc) {
    drawCube(c, base, 44 + lvl * 2, 12, const Color(0xFF616161));
    drawCube(c, base.translate(0, -12), 30, 6, const Color(0xFF8D6E63));
    final pivot = base.translate(0, -22);
    final len = 24.0 + lvl * 2 - rc * 6;
    final end = pivot + dir * len;
    c.drawLine(
        pivot.translate(0, 1.5),
        end.translate(0, 1.5),
        Paint()
          ..color = const Color(0xFF263238)
          ..strokeWidth = 12.0 + lvl * 2
          ..strokeCap = StrokeCap.round);
    c.drawLine(
        pivot,
        end,
        Paint()
          ..color = const Color(0xFF546E7A)
          ..strokeWidth = 9.0 + lvl * 2
          ..strokeCap = StrokeCap.round);
    c.drawCircle(end, 4.5 + lvl, Paint()..color = const Color(0xFF212121));
    c.drawCircle(pivot, 8, Paint()..color = const Color(0xFF455A64));
    // چرخ‌ها
    c.drawCircle(base.translate(-16, 4), 5, Paint()..color = const Color(0xFF3E2723));
    c.drawCircle(base.translate(16, 4), 5, Paint()..color = const Color(0xFF3E2723));
  }

  static void _mage(Canvas c, Offset base, int lvl, double t) {
    drawCube(c, base, 38, 8, const Color(0xFF6A4FA3));
    final h = 28.0 + lvl * 6;
    final b2 = base.translate(0, -8);
    drawCube(c, b2, 20, h, const Color(0xFF5E35B1));
    final top = b2.translate(0, -h - 14 + sin(t * 3) * 3);
    // هاله
    c.drawCircle(top, 14 + lvl * 2, Paint()..color = const Color(0x3380D8FF));
    // کریستال
    final cs = 7.0 + lvl;
    c.drawPath(
        Path()
          ..moveTo(top.dx, top.dy - cs * 1.5)
          ..lineTo(top.dx + cs, top.dy)
          ..lineTo(top.dx, top.dy + cs * 1.5)
          ..lineTo(top.dx - cs, top.dy)
          ..close(),
        Paint()..color = const Color(0xFF80D8FF));
    c.drawPath(
        Path()
          ..moveTo(top.dx, top.dy - cs * 1.5)
          ..lineTo(top.dx + cs, top.dy)
          ..lineTo(top.dx, top.dy)
          ..close(),
        Paint()..color = const Color(0xFFE1F5FE));
    for (int i = 0; i < 3; i++) {
      final a = t * 2.2 + i * 2.094;
      c.drawCircle(top + Offset(cos(a) * 15, sin(a) * 7), 2,
          Paint()..color = Colors.white);
    }
  }
}

/// آیکون کوچک برج برای دکمه‌ها
class DefenseIcon extends StatelessWidget {
  final DefenseKind kind;
  final int lvl;
  final double size;
  const DefenseIcon(this.kind, {super.key, this.lvl = 0, this.size = 50});

  @override
  Widget build(BuildContext context) => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _IconPainter(kind, lvl)));
}

class _IconPainter extends CustomPainter {
  final DefenseKind kind;
  final int lvl;
  _IconPainter(this.kind, this.lvl);
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height / 84;
    canvas.save();
    canvas.scale(s);
    DefensePainter.paint(canvas, Offset(size.width / s / 2, 64), kind, lvl);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IconPainter old) =>
      old.kind != kind || old.lvl != lvl;
}
