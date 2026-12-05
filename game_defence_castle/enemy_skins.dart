// =====================================================
//  فایل اسکین و مشخصات دشمن‌ها
//  برای اضافه کردن دنیای جدید: یک Map جدید به EnemySkins.worlds اضافه کن.
// =====================================================
import 'dart:math';
import 'package:flutter/material.dart';
import 'draw_utils.dart';

enum EnemyKind { goblin, orc, golem }

class EnemyStats {
  final String name;
  final double hp;
  final double speed; // پیکسل بر ثانیه روی صفحه‌ی منطقی
  final double armor; // 0..1 کاهش آسیب فیزیکی (جادو نادیده می‌گیرد)
  final int reward;
  final int leak; // اگر به قلعه برسد چند جان کم می‌کند
  final double height; // برای جای نوار جان
  const EnemyStats(this.name, this.hp, this.speed, this.armor, this.reward,
      this.leak, this.height);
}

const Map<EnemyKind, EnemyStats> kEnemyStats = {
  EnemyKind.goblin: EnemyStats('گابلین (سریع)', 60, 95, 0.0, 6, 1, 38),
  EnemyKind.orc: EnemyStats('اورک (متعادل)', 140, 62, 0.15, 11, 2, 54),
  EnemyKind.golem: EnemyStats('گولم (کند و زرهی)', 420, 38, 0.45, 26, 4, 72),
};

class EnemySkin {
  final Color body, dark, accent, eye;
  const EnemySkin(this.body, this.dark, this.accent, this.eye);
}

class EnemySkins {
  /// اسکین هر دنیا برای هر دشمن
  static const List<Map<EnemyKind, EnemySkin>> worlds = [
    // دنیای ۱: دشت سبز
    {
      EnemyKind.goblin: EnemySkin(
          Color(0xFF8BC34A), Color(0xFF558B2F), Color(0xFFCFD8DC), Color(0xFFFFEB3B)),
      EnemyKind.orc: EnemySkin(
          Color(0xFF6D8B3A), Color(0xFF3E4F20), Color(0xFFB0BEC5), Color(0xFFFF5252)),
      EnemyKind.golem: EnemySkin(
          Color(0xFF8D8D83), Color(0xFF5A5A52), Color(0xFFFFB74D), Color(0xFFFFB74D)),
    },
    // دنیای ۲: سرزمین یخ‌زده
    {
      EnemyKind.goblin: EnemySkin(
          Color(0xFF80DEEA), Color(0xFF26A0B5), Color(0xFFECEFF1), Color(0xFFFFFFFF)),
      EnemyKind.orc: EnemySkin(
          Color(0xFF90A4C8), Color(0xFF4F6490), Color(0xFFE3F2FD), Color(0xFF40C4FF)),
      EnemyKind.golem: EnemySkin(
          Color(0xFFB3E5FC), Color(0xFF6FA8C8), Color(0xFF00E5FF), Color(0xFF00E5FF)),
    },
  ];

  static EnemySkin of(int world, EnemyKind k) =>
      worlds[world % worlds.length][k]!;

  /// [base] = نقطه‌ی پای دشمن روی صفحه
  static void paint(Canvas c, Offset base, EnemyKind k, int world,
      {required double t,
      required bool faceLeft,
      required double hpFrac,
      required bool slowed,
      required double hit}) {
    final st = kEnemyStats[k]!;
    final skin = of(world, k);
    c.save();
    c.translate(base.dx, base.dy);
    // سایه
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 11),
        Paint()..color = const Color(0x55000000));
    if (slowed) {
      c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 38, height: 16),
          Paint()
            ..color = const Color(0xAA4FC3F7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
    if (faceLeft) c.scale(-1, 1);
    switch (k) {
      case EnemyKind.goblin:
        _goblin(c, skin, t, hit);
        break;
      case EnemyKind.orc:
        _orc(c, skin, t, hit);
        break;
      case EnemyKind.golem:
        _golem(c, skin, t, hit);
        break;
    }
    c.restore();

    // نوار جان
    const w = 30.0, h = 4.0;
    final top = base.translate(-w / 2, -st.height - 8);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(top.dx - 1, top.dy - 1, w + 2, h + 2),
            const Radius.circular(3)),
        Paint()..color = const Color(0xCC000000));
    final f = hpFrac.clamp(0.0, 1.0);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(top.dx, top.dy, w * f, h),
            const Radius.circular(2)),
        Paint()..color = Color.lerp(Colors.red, Colors.lightGreenAccent, f)!);
  }

  // ---------------- گابلین ----------------
  static void _goblin(Canvas c, EnemySkin s, double t, double hit) {
    final body = Paint()..color = tint(s.body, hit * 0.7);
    final ph = t * 16;
    final bob = sin(ph).abs() * 2;
    final leg = sin(ph) * 4;
    final lp = Paint()
      ..color = s.dark
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(-3, -7 - bob / 2), Offset(-3 + leg, 0), lp);
    c.drawLine(Offset(3, -7 - bob / 2), Offset(3 - leg, 0), lp);
    c.drawOval(
        Rect.fromCenter(center: Offset(0, -14 - bob), width: 15, height: 17),
        body);
    c.drawPath(
        Path()
          ..moveTo(-2, -28 - bob)
          ..lineTo(-13, -33 - bob)
          ..lineTo(-3, -22 - bob)
          ..close(),
        body);
    c.drawCircle(Offset(2, -26 - bob), 7.5, body);
    c.drawCircle(Offset(5.5, -27 - bob), 2.6, Paint()..color = s.eye);
    c.drawCircle(Offset(6.3, -27 - bob), 1.2, Paint()..color = Colors.black);
    c.drawLine(
        Offset(8, -14 - bob),
        Offset(17, -21 - bob),
        Paint()
          ..color = s.accent
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round);
  }

  // ---------------- اورک ----------------
  static void _orc(Canvas c, EnemySkin s, double t, double hit) {
    final body = Paint()..color = tint(s.body, hit * 0.7);
    final ph = t * 11;
    final bob = sin(ph).abs() * 2.5;
    final leg = sin(ph) * 5;
    final lp = Paint()
      ..color = s.dark
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(-5, -10 - bob / 2), Offset(-5 + leg, 0), lp);
    c.drawLine(Offset(5, -10 - bob / 2), Offset(5 - leg, 0), lp);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, -23 - bob), width: 24, height: 26),
            const Radius.circular(8)),
        body);
    c.drawRect(Rect.fromLTWH(-12, -20 - bob, 24, 5), Paint()..color = s.dark);
    c.drawCircle(Offset(3, -42 - bob), 9.5, body);
    c.drawArc(Rect.fromCircle(center: Offset(3, -43 - bob), radius: 10.5), pi,
        pi, true, Paint()..color = s.dark);
    c.drawCircle(Offset(7, -42 - bob), 2.4, Paint()..color = s.eye);
    // دندان‌ها
    final tusk = Paint()..color = Colors.white;
    c.drawPath(
        Path()
          ..moveTo(7, -37 - bob)
          ..lineTo(9, -31 - bob)
          ..lineTo(11, -37 - bob)
          ..close(),
        tusk);
    // تبر
    c.drawLine(
        Offset(12, -20 - bob),
        Offset(23, -42 - bob),
        Paint()
          ..color = const Color(0xFF6D4C41)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    c.drawPath(
        Path()
          ..moveTo(22, -42 - bob)
          ..lineTo(31, -46 - bob)
          ..lineTo(29, -33 - bob)
          ..close(),
        Paint()..color = s.accent);
  }

  // ---------------- گولم ----------------
  static void _golem(Canvas c, EnemySkin s, double t, double hit) {
    final body = Paint()..color = tint(s.body, hit * 0.7);
    final dark = Paint()..color = s.dark;
    final ph = t * 7;
    final bob = sin(ph).abs() * 2;
    final sw = sin(ph) * 4;
    // پاها
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(-13 + sw * 0.4, -16, 10, 16), const Radius.circular(3)),
        dark);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(3 - sw * 0.4, -16, 10, 16), const Radius.circular(3)),
        dark);
    // دست عقب
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(-27, -50 - bob + sw, 11, 28), const Radius.circular(5)),
        dark);
    c.drawCircle(Offset(-21, -20 - bob + sw), 8, dark);
    // بدنه
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, -36 - bob), width: 40, height: 38),
            const Radius.circular(7)),
        body);
    // ترک‌های درخشان
    final crack = Paint()
      ..color = s.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    c.drawPath(
        Path()
          ..moveTo(-8, -50 - bob)
          ..lineTo(-2, -41 - bob)
          ..lineTo(-9, -34 - bob)
          ..lineTo(-3, -26 - bob),
        crack);
    c.drawPath(
        Path()
          ..moveTo(10, -46 - bob)
          ..lineTo(6, -38 - bob)
          ..lineTo(12, -31 - bob),
        crack);
    // سر
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(3, -62 - bob), width: 22, height: 17),
            const Radius.circular(4)),
        body);
    c.drawRect(Rect.fromLTWH(7, -65 - bob, 8, 4), Paint()..color = s.eye);
    // دست جلو
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(17, -52 - bob - sw, 12, 30), const Radius.circular(5)),
        body);
    c.drawCircle(Offset(23, -21 - bob - sw), 9, body);
  }
}
