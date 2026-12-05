// =====================================================
//  زمین + بوت‌لودر + کش کامل
//
//  ۱) کل زمین (چمن پرجزئیات، مسیر خاکی، پایه‌ها، درخت‌ها، دروازه، قلعه)
//     یک بار داخل یک Picture رسم می‌شود.
//  ۲) این Picture در چند تکه (chunk) به تصویر واقعی (ui.Image) تبدیل می‌شود.
//  ۳) داخل بازی فقط همین تصاویر آماده کشیده می‌شوند؛ هیچ محاسبه‌ی زمین
//     وسط بازی انجام نمی‌شود.
//  ۴) پرنده‌ی ریز متحرک جدا و فقط با تابع paintBird کشیده می‌شود.
// =====================================================
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'draw_utils.dart';
import 'iso.dart';
import 'worlds.dart';

/// تصویرهای آماده‌ی زمین
class TerrainCache {
  final List<ui.Image> chunks;
  final double chunkW; // عرض هر تکه در مختصات دنیا
  final double rasterScale;
  final double worldW, worldH;
  TerrainCache(
      this.chunks, this.chunkW, this.rasterScale, this.worldW, this.worldH);

  void paint(Canvas c, double viewL, double viewR) {
    final p = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = false;
    for (int k = 0; k < chunks.length; k++) {
      final x0 = k * chunkW;
      if (x0 > viewR || x0 + chunkW + 2 < viewL) continue;
      final img = chunks[k];
      c.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          Rect.fromLTWH(x0, 0, img.width / rasterScale, img.height / rasterScale),
          p);
    }
  }

  /// پرنده‌ی ریز متحرک (بدون state؛ فقط تابعی از زمان به ثانیه).
  /// بعد از paint صدا بزن: terrain.paintBird(c, elapsedSeconds, viewL, viewR)
  void paintBird(Canvas c, double t, double viewL, double viewR) {
    final vw = viewR - viewL;
    if (vw <= 0) return;

    // مسیر نرم داخل محدوده‌ی دید
    final ph = t * 0.32;
    final x = viewL + vw * (0.5 + 0.40 * sin(ph));
    final dir = cos(ph) >= 0 ? 1.0 : -1.0;

    final gTop = Iso.topPad + 20;
    final gH = max(40.0, worldH - Iso.topPad - 80);
    final gy = gTop + gH * (0.45 + 0.30 * sin(t * 0.21 + 1.3)); // y سایه روی زمین
    final alt = 34 + 6 * sin(t * 0.9); // ارتفاع پرواز
    final by = gy - alt + sin(t * 8) * 0.8; // کمی بالا و پایین

    // سایه روی چمن
    final sh = (1.0 - (alt - 28) / 40).clamp(0.5, 1.0);
    c.drawOval(Rect.fromCenter(center: Offset(x, gy), width: 12 * sh, height: 4 * sh),
        Paint()..color = const Color(0x33000000));

    final flap = sin(t * 16);
    c.save();
    c.translate(x, by);
    c.scale(dir, 1);

    // بال دور (تیره‌تر)
    _wing(c, flap * 0.85, const Color(0xFF5D4037));

    // دم
    c.drawPath(
        Path()
          ..moveTo(-5, -1)
          ..lineTo(-12, -2.5)
          ..lineTo(-12, 1.5)
          ..lineTo(-5, 1.5)
          ..close(),
        Paint()..color = const Color(0xFF4E342E));

    // بدن و سینه
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 14, height: 7),
        Paint()..color = const Color(0xFF6D4C41));
    c.drawOval(Rect.fromCenter(center: const Offset(1, 1.4), width: 9, height: 3.8),
        Paint()..color = const Color(0xFFD7B899));

    // سر
    c.drawCircle(const Offset(6, -2), 3.3, Paint()..color = const Color(0xFF7B5646));
    c.drawCircle(const Offset(7.1, -2.7), 0.8, Paint()..color = Colors.black);
    // نوک
    c.drawPath(
        Path()
          ..moveTo(8.8, -2.9)
          ..lineTo(12.6, -1.7)
          ..lineTo(8.8, -0.8)
          ..close(),
        Paint()..color = const Color(0xFFFFA726));

    // بال نزدیک
    _wing(c, flap, const Color(0xFF8D6E63));
    c.restore();
  }

  static void _wing(Canvas c, double flap, Color col) {
    final tip = Offset(-4, -1 - 9 * flap);
    final path = Path()
      ..moveTo(-4, -1)
      ..quadraticBezierTo(-6, -2 - 5 * flap, tip.dx - 3, tip.dy)
      ..quadraticBezierTo(0, -2 - 6 * flap, 3, -1)
      ..close();
    c.drawPath(path, Paint()..color = col);
  }

  void dispose() {
    for (final i in chunks) {
      i.dispose();
    }
  }
}

class LoadedLevel {
  final LevelData level;
  final TerrainCache terrain;
  LoadedLevel(this.level, this.terrain);
}

typedef ProgressCb = void Function(double progress, String label);

/// بوت‌لودر: همه‌چیز را قبل از بازی می‌سازد و کش می‌کند
class TerrainLoader {
  static final Map<String, TerrainCache> _cache = {};
  static const int _maxCached = 3;
  static const int _chunkPx = 1024;

  static Future<void> _yield() =>
      Future.delayed(const Duration(milliseconds: 16));

  static Future<LoadedLevel> load(int world, int levelNo, Size viewport,
      double dpr, ProgressCb onProgress) async {
    onProgress(0.02, 'ساخت نقشه و مسیر…');
    await _yield();
    final lv = LevelData.build(kWorlds[world], levelNo);

    final worldW = TerrainBuilder.worldW(lv);
    final worldH = TerrainBuilder.worldH(lv);
    final fitScale = viewport.height <= 0 ? 1.0 : viewport.height / worldH;
    final rs = (fitScale * dpr).clamp(1.0, 3.0).toDouble();
    final key = '$world:$levelNo:${rs.toStringAsFixed(1)}';

    final hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit; // تازه‌ترین
      onProgress(1, 'آماده!');
      return LoadedLevel(lv, hit);
    }

    onProgress(0.10, 'رسم چمن و مسیر خاکی…');
    await _yield();
    final scene = TerrainBuilder.buildScene(lv);

    onProgress(0.25, 'رسم درخت‌ها، پایه‌ها و قلعه…');
    await _yield();

    final chunkW = _chunkPx / rs;
    final n = (worldW / chunkW).ceil();
    final pxH = (worldH * rs).ceil();
    final images = <ui.Image>[];
    for (int k = 0; k < n; k++) {
      final x0 = k * chunkW;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.scale(rs);
      c.translate(-x0, 0);
      c.clipRect(Rect.fromLTWH(x0, 0, chunkW + 2 / rs, worldH));
      c.drawPicture(scene);
      final pic = rec.endRecording();
      final img = await pic.toImage(_chunkPx + 2, pxH);
      pic.dispose();
      images.add(img);
      onProgress(0.25 + 0.70 * (k + 1) / n, 'ذخیره‌ی زمین ${k + 1} از $n');
      await _yield();
    }
    scene.dispose();

    final cache = TerrainCache(images, chunkW, rs, worldW, worldH);
    _cache[key] = cache;
    while (_cache.length > _maxCached) {
      final oldest = _cache.keys.first;
      _cache.remove(oldest)!.dispose();
    }
    onProgress(1, 'آماده!');
    await _yield();
    return LoadedLevel(lv, cache);
  }
}

// دسته‌بندی تیغه‌های چمن بر اساس رنگ (برای رسم دسته‌ای و سریع)
class _Blades {
  final List<List<double>> b;
  _Blades(int n) : b = List.generate(n, (_) => <double>[]);
  void add(int k, Offset a, Offset t) {
    b[k]
      ..add(a.dx)
      ..add(a.dy)
      ..add(t.dx)
      ..add(t.dy);
  }
}

// =====================================================
//  رسم صحنه‌ی ثابت
// =====================================================
class TerrainBuilder {
  static double worldW(LevelData lv) => lv.mapW + 80;
  static double worldH(LevelData lv) =>
      lv.mapH * Iso.yScale + Iso.topPad + 40;

  static Offset _s(Offset p) => Iso.toScreen(p);

  static ui.Picture buildScene(LevelData lv) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final th = lv.world.theme;
    final r = Random(lv.seed ^ 0x5bd1e95);
    final W = lv.mapW, H = lv.mapH;
    final rect =
        Rect.fromLTRB(0, Iso.topPad - 20, W + 80, Iso.topPad + H * 0.5 + 20);

    // ---------- چمن: پایه با گرادیان عمق ----------
    c.save();
    c.clipRect(rect);
    c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tint(th.tileA, 0.14),
              th.tileA,
              shade(th.tileA, 0.12),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(rect));

    // شطرنجی خیلی ملایم لوزی (حس ایزومتریک)
    final cols = (W / Iso.tile).ceil() + 1;
    final rows = (H / (Iso.tile / 2)).ceil() + 1;
    final tp = Paint()..color = th.tileB.withAlpha(110);
    for (int j = -1; j <= rows; j++) {
      for (int i = -1; i <= cols; i++) {
        if (((i + j) & 1) != 0) continue;
        final p = Offset(i * Iso.tile + (j.isOdd ? Iso.tile / 2 : 0),
            j * Iso.tile / 2);
        c.drawPath(diamondPath(_s(p), Iso.tile), tp);
      }
    }

    // لکه‌های نور و سایه‌ی بزرگ و نرم (بلور) برای طبیعی شدن
    final blurBig = MaskFilter.blur(BlurStyle.normal, 22);
    for (int n = 0; n < 90; n++) {
      final ctr = Offset(rect.left + r.nextDouble() * rect.width,
          rect.top + r.nextDouble() * rect.height);
      final w = 120 + r.nextDouble() * 240, h = 36 + r.nextDouble() * 70;
      final light = r.nextBool();
      final col = light
          ? tint(th.tileA, 0.5).withAlpha(46)
          : shade(th.tileA, 0.45).withAlpha(40);
      c.drawOval(Rect.fromCenter(center: ctr, width: w, height: h),
          Paint()
            ..color = col
            ..maskFilter = blurBig);
    }

    // ---------- مسیر خاکی (در صفحه‌ی منطقی رسم و فشرده می‌شود) ----------
    c.save();
    c.translate(Iso.padX, Iso.topPad);
    c.scale(1, Iso.yScale);
    final pp = Path()..moveTo(lv.path.first.dx, lv.path.first.dy);
    for (final p in lv.path.skip(1)) {
      pp.lineTo(p.dx, p.dy);
    }
    Paint stroke(double w, Color col) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // هاله‌ی تیره‌ی چمن اطراف مسیر (انتقال نرم چمن به خاک)
    c.drawPath(
        pp,
        stroke(150, shade(th.tileA, 0.35).withAlpha(70))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10));

    c.save();
    c.translate(0, 14);
    c.drawPath(pp, stroke(122, const Color(0x33000000))); // سایه
    c.restore();
    c.drawPath(pp, stroke(112, th.pathSide)); // لبه
    c.drawPath(pp, stroke(96, th.pathA)); // خاک اصلی
    c.drawPath(pp, stroke(62, tint(th.pathA, 0.10).withAlpha(150))); // وسط روشن‌تر
    c.drawPath(pp, stroke(24, shade(th.pathA, 0.12).withAlpha(60))); // رد چرخ
    c.restore();

    // سنگریزه‌های ریز روی مسیر
    final L = lv.pathLength;
    Offset normalAt(double d) {
      final dir = lv.dirAt(d);
      final len = dir.distance;
      return len == 0 ? const Offset(0, 1) : Offset(-dir.dy / len, dir.dx / len);
    }

    for (int n = 0; n < 380; n++) {
      final d = r.nextDouble() * L;
      final q = _s(lv.pointAt(d) + normalAt(d) * ((r.nextDouble() * 2 - 1) * 38));
      final big = r.nextDouble() < 0.25;
      c.drawOval(
          Rect.fromCenter(
              center: q, width: big ? 6 : 3.5, height: big ? 3.2 : 2),
          Paint()
            ..color = r.nextBool() ? shade(th.pathA, 0.22) : tint(th.pathA, 0.25));
    }

    // ---------- تیغه‌های چمن (هزاران عدد، دسته‌ای رسم می‌شوند) ----------
    final bladeCols = th.snow
        ? <Color>[
            const Color(0xFFB3E5FC),
            const Color(0xFFE1F5FE),
            Colors.white,
            const Color(0xFFCFD8DC),
            const Color(0xFFFFFFFF),
          ]
        : <Color>[
            shade(th.tileA, 0.38),
            shade(th.tileA, 0.22),
            tint(th.tileA, 0.12),
            tint(th.tileA, 0.30),
            Color.lerp(tint(th.tileA, 0.40), const Color(0xFFD4E157), 0.28)!,
          ];
    final bl = _Blades(bladeCols.length);

    void clump(Offset q, double depth, {double size = 1.0}) {
      final s = (0.75 + 0.5 * depth) * size;
      final nb = 3 + r.nextInt(3);
      for (int i = 0; i < nb; i++) {
        final off = (i - (nb - 1) / 2);
        final lean = off * 2.2 * s + (r.nextDouble() - 0.5) * 1.6;
        final h = (4 + r.nextDouble() * 6) * s;
        final k = r.nextDouble() < 0.15 ? 4 : r.nextInt(4);
        bl.add(k, q.translate(off * 1.1 * s, 0), q.translate(off * 1.1 * s + lean, -h));
      }
    }

    final area = W * H;
    final clumpN = min(5200, (area / 800).round());
    for (int n = 0; n < clumpN; n++) {
      final p = Offset(r.nextDouble() * W, r.nextDouble() * H);
      if (LevelData.distToPath(lv.path, p) < 64) continue;
      clump(_s(p), p.dy / H);
    }

    // حاشیه‌ی پرپشت‌تر چمن کنار مسیر + سنگ
    for (int n = 0; n < 700; n++) {
      final d = r.nextDouble() * L;
      final side = r.nextBool() ? 1.0 : -1.0;
      final pp2 = lv.pointAt(d) + normalAt(d) * (side * (56 + r.nextDouble() * 12));
      clump(_s(pp2), (pp2.dy / H).clamp(0.0, 1.0), size: 1.25);
    }

    final bladePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (int k = 0; k < bl.b.length; k++) {
      if (bl.b[k].isEmpty) continue;
      c.drawRawPoints(ui.PointMode.lines, Float32List.fromList(bl.b[k]),
          bladePaint..color = bladeCols[k]);
    }

    // سنگ‌های کنار مسیر
    for (int n = 0; n < 130; n++) {
      final d = r.nextDouble() * L;
      final side = r.nextBool() ? 1.0 : -1.0;
      final q = _s(lv.pointAt(d) + normalAt(d) * (side * (58 + r.nextDouble() * 10)));
      _rock(c, q, 0.8 + r.nextDouble() * 0.6, th);
    }

    // ---------- جزئیات روی چمن ----------
    const flowers = [
      Color(0xFFFFEB3B),
      Color(0xFFFF8A80),
      Color(0xFFFFFFFF),
      Color(0xFFB39DDB),
      Color(0xFFFFB74D),
      Color(0xFF81D4FA),
    ];

    if (th.snow) {
      // تپه‌های برفی کوچک، درخشش و سنگ یخی
      for (int n = 0; n < 220; n++) {
        final p = Offset(r.nextDouble() * W, r.nextDouble() * H);
        if (LevelData.distToPath(lv.path, p) < 70) continue;
        final q = _s(p);
        final k = r.nextDouble();
        if (k < 0.45) {
          final w = 14 + r.nextDouble() * 16;
          c.drawOval(Rect.fromCenter(center: q.translate(0, 1.5), width: w, height: w * 0.4),
              Paint()..color = const Color(0x22607D8B));
          c.drawOval(Rect.fromCenter(center: q, width: w, height: w * 0.4),
              Paint()..color = Colors.white);
          c.drawOval(
              Rect.fromCenter(center: q.translate(-w * 0.12, -1), width: w * 0.5, height: w * 0.18),
              Paint()..color = const Color(0xFFE3F2FD));
        } else if (k < 0.8) {
          final sp = Paint()
            ..color = const Color(0xFFB3E5FC)
            ..strokeWidth = 1.2;
          c.drawLine(q.translate(-3.5, 0), q.translate(3.5, 0), sp);
          c.drawLine(q.translate(0, -2.2), q.translate(0, 2.2), sp);
          c.drawCircle(q, 0.9, Paint()..color = Colors.white);
        } else {
          _rock(c, q, 0.9, th);
        }
      }
    } else {
      // گل‌ها به‌صورت خوشه‌ای
      for (int g = 0; g < 55; g++) {
        final ctr = Offset(r.nextDouble() * W, r.nextDouble() * H);
        final base = flowers[r.nextInt(flowers.length)];
        final cnt = 3 + r.nextInt(5);
        for (int i = 0; i < cnt; i++) {
          final p = ctr + Offset((r.nextDouble() - 0.5) * 70, (r.nextDouble() - 0.5) * 40);
          if (p.dx < 0 || p.dx > W || p.dy < 0 || p.dy > H) continue;
          if (LevelData.distToPath(lv.path, p) < 70) continue;
          final col = r.nextDouble() < 0.75 ? base : flowers[r.nextInt(flowers.length)];
          _flower(c, _s(p), col, 0.85 + 0.45 * (p.dy / H), th);
        }
      }

      // شبدر
      for (int n = 0; n < 70; n++) {
        final p = Offset(r.nextDouble() * W, r.nextDouble() * H);
        if (LevelData.distToPath(lv.path, p) < 70) continue;
        final q = _s(p);
        final cc = Paint()..color = tint(th.tileA, 0.22);
        for (int k = 0; k < 3; k++) {
          final a = k * 2 * pi / 3 - pi / 2;
          c.drawCircle(q + Offset(cos(a) * 2.0, sin(a) * 1.3 - 1.5), 1.7, cc);
        }
        c.drawCircle(q.translate(0, -1.5), 0.7, Paint()..color = shade(th.tileA, 0.1));
      }

      // تکه‌های خاک و علف خشک
      for (int n = 0; n < 40; n++) {
        final p = Offset(r.nextDouble() * W, r.nextDouble() * H);
        if (LevelData.distToPath(lv.path, p) < 70) continue;
        final q = _s(p);
        c.drawOval(Rect.fromCenter(center: q, width: 16 + r.nextDouble() * 10, height: 6),
            Paint()..color = th.pathA.withAlpha(60));
      }

      // قارچ‌های کوچک
      for (int n = 0; n < 14; n++) {
        final p = Offset(r.nextDouble() * W, r.nextDouble() * H);
        if (LevelData.distToPath(lv.path, p) < 80) continue;
        _mushroom(c, _s(p), 0.8 + r.nextDouble() * 0.4);
      }

      // سنگ‌های پراکنده
      for (int n = 0; n < 70; n++) {
        final p = Offset(r.nextDouble() * W, r.nextDouble() * H);
        if (LevelData.distToPath(lv.path, p) < 70) continue;
        _rock(c, _s(p), 0.7 + r.nextDouble() * 0.7, th);
      }
    }
    c.restore(); // پایان clip

    // ---------- لبه‌ی جلویی زمین (قالب بلوکی) ----------
    final front = Rect.fromLTRB(rect.left, rect.bottom, rect.right, rect.bottom + 14);
    c.drawRect(front, Paint()..color = th.tileSide);
    c.drawRect(Rect.fromLTRB(front.left, front.bottom - 5, front.right, front.bottom),
        Paint()..color = shade(th.tileSide, 0.25));
    c.drawLine(rect.bottomLeft, rect.bottomRight,
        Paint()
          ..color = tint(th.tileA, 0.2)
          ..strokeWidth = 2);
    c.drawRect(Rect.fromLTRB(front.left, front.bottom, front.right, front.bottom + 5),
        Paint()..color = const Color(0x33000000));

    // حاشیه‌ی ناهموار چمن روی لبه‌ی جلویی
    final fringe = Path()..moveTo(rect.left, rect.bottom + 1);
    for (double x = rect.left; x < rect.right; x += 6) {
      fringe
        ..lineTo(x + 2, rect.bottom - 2 - r.nextDouble() * 4)
        ..lineTo(x + 6, rect.bottom + 1);
    }
    fringe.close();
    c.drawPath(fringe, Paint()..color = shade(th.tileA, 0.10));
    // رگه‌های خاک روی لبه
    for (double x = rect.left; x < rect.right; x += 9 + r.nextDouble() * 18) {
      c.drawLine(Offset(x, front.top + 3), Offset(x, front.top + 3 + 3 + r.nextDouble() * 4),
          Paint()
            ..color = shade(th.tileSide, 0.18)
            ..strokeWidth = 1.4);
    }

    // ---------- پایه‌های ساخت ----------
    final slots = [...lv.slots]..sort((a, b) => a.pos.dy.compareTo(b.pos.dy));
    for (final s in slots) {
      final sc = _s(s.pos);
      switch (s.kind) {
        case SlotKind.grass:
          drawCube(c, sc, 56, 3, th.plank, outline: const Color(0x55000000));
          break;
        case SlotKind.hill:
          drawCube(c, sc, 66, 14, th.hillTop,
              left: th.hillSide, right: shade(th.hillSide, 0.25));
          break;
        case SlotKind.rune:
          drawCube(c, sc, 58, 6, th.runeTop, outline: const Color(0x66000000));
          final ctr = sc.translate(0, -6);
          final rp = Paint()
            ..color = th.runeGlow
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6;
          c.drawOval(Rect.fromCenter(center: ctr, width: 34, height: 17), rp);
          for (int k = 0; k < 3; k++) {
            final a = k * pi / 3;
            c.drawLine(ctr + Offset(cos(a) * 17, sin(a) * 8.5),
                ctr - Offset(cos(a) * 17, sin(a) * 8.5), rp);
          }
          break;
      }
    }

    // ---------- اشیای بلند ثابت (درخت، دروازه، قلعه) مرتب بر اساس عمق ----------
    final objs = <MapEntry<double, VoidCallback>>[];
    for (final p in lv.trees) {
      objs.add(MapEntry(p.dy, () => drawTree(c, _s(p), p, th)));
    }
    final gate = lv.path.first;
    for (final off in const [-54.0, 54.0]) {
      final gp = gate.translate(0, off);
      objs.add(MapEntry(gp.dy, () {
        final sp = _s(gp);
        drawCube(c, sp, 18, 48, const Color(0xFF8D6E63));
        drawPyramid(c, sp.translate(0, -48), 24, 12, const Color(0xFFB71C1C));
      }));
    }
    final castlePos = lv.path.last.translate(46, 0);
    objs.add(MapEntry(castlePos.dy, () => drawCastle(c, _s(castlePos))));
    objs.sort((a, b) => a.key.compareTo(b.key));
    for (final o in objs) {
      o.value();
    }

    return rec.endRecording();
  }

  // ---------- اجزای ریز ----------
  static void _flower(Canvas c, Offset q, Color col, double s, WorldTheme th) {
    c.drawOval(Rect.fromCenter(center: q.translate(0, 0.5), width: 5 * s, height: 2 * s),
        Paint()..color = const Color(0x22000000));
    final head = q.translate(0, -5.5 * s);
    c.drawLine(
        q,
        head,
        Paint()
          ..color = shade(th.tileA, 0.30)
          ..strokeWidth = 1.1);
    final pp = Paint()..color = col;
    for (int k = 0; k < 5; k++) {
      final a = k * 2 * pi / 5 - pi / 2;
      c.drawCircle(head + Offset(cos(a) * 1.9 * s, sin(a) * 1.5 * s), 1.5 * s, pp);
    }
    c.drawCircle(head, 1.1 * s, Paint()..color = const Color(0xFFFFC107));
  }

  static void _rock(Canvas c, Offset q, double s, WorldTheme th) {
    c.drawOval(Rect.fromCenter(center: q.translate(1, 1.8 * s), width: 10 * s, height: 4 * s),
        Paint()..color = const Color(0x33000000));
    c.drawOval(Rect.fromCenter(center: q, width: 9 * s, height: 5.5 * s),
        Paint()..color = th.snow ? const Color(0xFF90A4AE) : const Color(0xFF8D8D8D));
    c.drawOval(
        Rect.fromCenter(center: q.translate(-0.8 * s, -0.9 * s), width: 6 * s, height: 3 * s),
        Paint()..color = th.snow ? const Color(0xFFCFD8DC) : const Color(0xFFB8B8B8));
    c.drawOval(
        Rect.fromCenter(center: q.translate(-1.6 * s, -1.4 * s), width: 2.4 * s, height: 1.2 * s),
        Paint()..color = const Color(0x66FFFFFF));
  }

  static void _mushroom(Canvas c, Offset q, double s) {
    c.drawOval(Rect.fromCenter(center: q.translate(0, 0.5), width: 8 * s, height: 3 * s),
        Paint()..color = const Color(0x33000000));
    c.drawRect(Rect.fromLTWH(q.dx - 1.2 * s, q.dy - 4 * s, 2.4 * s, 4 * s),
        Paint()..color = const Color(0xFFF5F0E1));
    c.drawOval(Rect.fromCenter(center: q.translate(0, -4.5 * s), width: 8 * s, height: 5.5 * s),
        Paint()..color = const Color(0xFFE53935));
    final dot = Paint()..color = Colors.white;
    c.drawCircle(q.translate(-1.8 * s, -4.8 * s), 0.8 * s, dot);
    c.drawCircle(q.translate(1.6 * s, -5.3 * s), 0.7 * s, dot);
    c.drawCircle(q.translate(0.2 * s, -3.6 * s), 0.6 * s, dot);
  }

  static void drawTree(Canvas c, Offset b, Offset p, WorldTheme th) {
    final v = ((p.dx * 7 + p.dy * 13).floor().abs()) % 3;
    final h = 26.0 + v * 8;
    c.drawOval(Rect.fromCenter(center: b, width: 24, height: 9),
        Paint()..color = const Color(0x33000000));
    c.drawRect(Rect.fromLTWH(b.dx - 2.5, b.dy - 10, 5, 10),
        Paint()..color = th.trunk);
    if (th.snow) {
      for (int i = 0; i < 3; i++) {
        final y = b.dy - 8 - i * (h / 4);
        final w = 22.0 - i * 5;
        c.drawPath(
            Path()
              ..moveTo(b.dx, y - h / 3)
              ..lineTo(b.dx + w / 2, y)
              ..lineTo(b.dx - w / 2, y)
              ..close(),
            Paint()..color = th.leaf);
        c.drawPath(
            Path()
              ..moveTo(b.dx, y - h / 3)
              ..lineTo(b.dx + w / 4, y - h / 6)
              ..lineTo(b.dx - w / 4, y - h / 6)
              ..close(),
            Paint()..color = Colors.white);
      }
    } else {
      final cy = b.dy - h * 0.7;
      c.drawCircle(Offset(b.dx, cy), 11.0 + v * 2, Paint()..color = th.leaf);
      c.drawCircle(Offset(b.dx - 5, cy - 4), 7, Paint()..color = th.leaf2);
    }
  }

  static void drawCastle(Canvas c, Offset base) {
    const stone = Color(0xFFBDBDBD);
    const red = Color(0xFFC62828);
    drawCube(c, base, 100, 42, stone);
    drawCube(c, base.translate(0, -42), 46, 28, const Color(0xFFCFCFCF));
    drawPyramid(c, base.translate(0, -70), 56, 34, red);
    c.drawLine(
        base.translate(0, -104),
        base.translate(0, -130),
        Paint()
          ..color = const Color(0xFF5D4037)
          ..strokeWidth = 2);
    c.drawPath(
        Path()
          ..moveTo(base.dx, base.dy - 130)
          ..lineTo(base.dx + 16, base.dy - 125)
          ..lineTo(base.dx, base.dy - 119)
          ..close(),
        Paint()..color = const Color(0xFFFFD54F));
    for (final dx in const [-40.0, 40.0]) {
      final b = base.translate(dx, 10);
      drawCube(c, b, 30, 66, const Color(0xFFB0B0B0));
      drawPyramid(c, b.translate(0, -66), 38, 26, red);
    }
    c.drawOval(
        Rect.fromCenter(center: base.translate(0, 8), width: 16, height: 10),
        Paint()..color = const Color(0xFF3E2723));
  }
}
