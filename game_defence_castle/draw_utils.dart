import 'package:flutter/material.dart';

Color shade(Color c, double f) => Color.lerp(c, Colors.black, f)!;
Color tint(Color c, double f) => Color.lerp(c, Colors.white, f)!;

/// مکعب ایزومتریک. [base] مرکز لوزی پایین مکعب است.
void drawCube(Canvas c, Offset base, double w, double h, Color top,
    {Color? left, Color? right, Color? outline}) {
  final l = left ?? shade(top, 0.25);
  final r = right ?? shade(top, 0.42);
  final hw = w / 2, hh = w / 4;
  final bx = base.dx, by = base.dy;
  final n = Offset(bx, by - h - hh);
  final e = Offset(bx + hw, by - h);
  final s = Offset(bx, by - h + hh);
  final wv = Offset(bx - hw, by - h);
  final sb = Offset(bx, by + hh);
  final eb = Offset(bx + hw, by);
  final wb = Offset(bx - hw, by);

  c.drawPath(
      Path()
        ..moveTo(wv.dx, wv.dy)
        ..lineTo(s.dx, s.dy)
        ..lineTo(sb.dx, sb.dy)
        ..lineTo(wb.dx, wb.dy)
        ..close(),
      Paint()..color = l);
  c.drawPath(
      Path()
        ..moveTo(e.dx, e.dy)
        ..lineTo(s.dx, s.dy)
        ..lineTo(sb.dx, sb.dy)
        ..lineTo(eb.dx, eb.dy)
        ..close(),
      Paint()..color = r);
  final topPath = Path()
    ..moveTo(n.dx, n.dy)
    ..lineTo(e.dx, e.dy)
    ..lineTo(s.dx, s.dy)
    ..lineTo(wv.dx, wv.dy)
    ..close();
  c.drawPath(topPath, Paint()..color = top);
  if (outline != null) {
    c.drawPath(
        topPath,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }
}

/// هرم (سقف) ایزومتریک
void drawPyramid(Canvas c, Offset base, double w, double h, Color color) {
  final hw = w / 2, hh = w / 4;
  final apex = Offset(base.dx, base.dy - h);
  final e = Offset(base.dx + hw, base.dy);
  final s = Offset(base.dx, base.dy + hh);
  final wv = Offset(base.dx - hw, base.dy);
  c.drawPath(
      Path()
        ..moveTo(wv.dx, wv.dy)
        ..lineTo(s.dx, s.dy)
        ..lineTo(apex.dx, apex.dy)
        ..close(),
      Paint()..color = shade(color, 0.15));
  c.drawPath(
      Path()
        ..moveTo(e.dx, e.dy)
        ..lineTo(s.dx, s.dy)
        ..lineTo(apex.dx, apex.dy)
        ..close(),
      Paint()..color = shade(color, 0.38));
}

Path diamondPath(Offset ctr, double w) {
  final hw = w / 2, hh = w / 4;
  return Path()
    ..moveTo(ctr.dx, ctr.dy - hh)
    ..lineTo(ctr.dx + hw, ctr.dy)
    ..lineTo(ctr.dx, ctr.dy + hh)
    ..lineTo(ctr.dx - hw, ctr.dy)
    ..close();
}
