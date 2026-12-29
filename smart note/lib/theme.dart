import 'dart:math' as math;
import 'dart:ui' show PointMode;
import 'package:flutter/material.dart';
import 'store.dart';

/// "Paper" palette: warm cream sheets, ink-brown text, terracotta accents.
class P {
  static const cream = Color(0xFFFBF5E6), creamDeep = Color(0xFFF1E7CF), paper = Color(0xFFFFFDF6);
  static const ink = Color(0xFF3B2F2F), inkSoft = Color(0xFF857462), line = Color(0xFFE6D9BA);
  static const terracotta = Color(0xFFC8553D), sage = Color(0xFF5F9279), mustard = Color(0xFFE2A93B), sky = Color(0xFF5B8DB8);
  static const night = Color(0xFF1E1A15), nightCard = Color(0xFF2B251E);
}

const kPastels = <Color>[
  Color(0xFFFFF0B3), Color(0xFFFFD8C4), Color(0xFFD6EED1), Color(0xFFD2E7F6),
  Color(0xFFE4D8F4), Color(0xFFFAD3E0), Color(0xFFEAD8BC),
];
const kTapes = <Color>[P.mustard, P.sage, P.sky, P.terracotta];

String? serifFor() => ['en', 'fr', 'ru', 'es'].contains(store.lang) ? 'serif' : null;
bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final bg = dark ? P.night : P.cream;
  final fg = dark ? const Color(0xFFF1E7D4) : P.ink;
  final scheme = ColorScheme.fromSeed(seedColor: P.terracotta, brightness: b).copyWith(
    surface: bg, onSurface: fg,
    primary: dark ? const Color(0xFFE88B72) : P.terracotta,
    surfaceContainerHighest: dark ? P.nightCard : P.creamDeep,
    surfaceContainerHigh: dark ? P.nightCard : P.paper,
  );
  return ThemeData(
    useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, foregroundColor: fg),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary, foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

// ---------- painters
class LinesPainter extends CustomPainter {
  final double spacing; final Color color;
  LinesPainter(this.spacing, this.color);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = color..strokeWidth = 1;
    for (double y = spacing; y < s.height; y += spacing) { c.drawLine(Offset(0, y), Offset(s.width, y), p); }
  }
  @override
  bool shouldRepaint(covariant LinesPainter o) => o.spacing != spacing || o.color != color;
}

class DotsPainter extends CustomPainter {
  final Color color;
  DotsPainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final pts = <Offset>[];
    for (double y = 14; y < s.height; y += 26) { for (double x = 14; x < s.width; x += 26) { pts.add(Offset(x, y)); } }
    c.drawPoints(PointMode.points, pts, Paint()..color = color..strokeWidth = 2..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(covariant DotsPainter o) => o.color != color;
}

class _Squiggle extends CustomPainter {
  final Color color;
  _Squiggle(this.color);
  @override
  void paint(Canvas c, Size s) {
    final path = Path()..moveTo(0, s.height / 2);
    for (double x = 0; x <= s.width; x += 2) { path.lineTo(x, s.height / 2 + math.sin(x / 5) * 3); }
    c.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.4..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

class RingPainter extends CustomPainter {
  final double progress, width; final Color color, track;
  RingPainter(this.progress, this.color, this.track, {this.width = 12});
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(width / 2, width / 2, s.width - width, s.height - width);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = width..strokeCap = StrokeCap.round;
    c.drawArc(r, 0, math.pi * 2, false, p..color = track);
    c.drawArc(r, -math.pi / 2, math.pi * 2 * progress.clamp(0, 1), false, p..color = color);
  }
  @override
  bool shouldRepaint(covariant RingPainter o) => o.progress != progress || o.color != color;
}

// ---------- widgets
class PaperBackground extends StatelessWidget {
  final Widget child;
  const PaperBackground({super.key, required this.child});
  @override
  Widget build(BuildContext c) => Stack(fit: StackFit.expand, children: [
        RepaintBoundary(child: CustomPaint(painter: DotsPainter(isDark(c) ? Colors.white10 : P.line.withOpacity(.55)))),
        child,
      ]);
}

class _FoldPainter extends CustomPainter {
  final Color color;
  _FoldPainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final flap = Path()..moveTo(0, s.height)..lineTo(s.width, s.height)..lineTo(s.width, 0)..close();
    c.drawShadow(flap, Colors.black, 2, false);
    c.drawPath(flap, Paint()..color = color);
  }
  @override
  bool shouldRepaint(covariant _FoldPainter o) => o.color != color;
}

/// Sticky-note card: soft shadow, optional tape and a folded bottom corner.
class PaperCard extends StatelessWidget {
  final Widget child; final Color? color, tape; final EdgeInsets padding;
  final double angle, radius; final VoidCallback? onTap, onLongPress; final bool fold;
  const PaperCard({super.key, required this.child, this.color, this.tape, this.padding = const EdgeInsets.all(14),
      this.angle = 0, this.radius = 14, this.onTap, this.onLongPress, this.fold = true});
  @override
  Widget build(BuildContext c) {
    final dark = isDark(c);
    final br = BorderRadius.circular(radius);
    final base = color ?? (dark ? P.nightCard : P.paper);
    final card = Container(
      decoration: BoxDecoration(
        color: base, borderRadius: br,
        border: Border.all(color: dark ? Colors.white10 : P.line.withOpacity(.8)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .35 : .13), blurRadius: 10, offset: const Offset(2, 5))],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: Stack(children: [
          Material(
            color: Colors.transparent,
            child: InkWell(borderRadius: br, onTap: onTap, onLongPress: onLongPress, child: Padding(padding: padding, child: child)),
          ),
          if (fold)
            Positioned(right: 0, bottom: 0, child: IgnorePointer(
              child: CustomPaint(size: const Size(20, 20), painter: _FoldPainter(Color.alphaBlend(Colors.black.withOpacity(dark ? .35 : .12), base))))),
        ]),
      ),
    );
    Widget w = tape == null
        ? card
        : Stack(children: [
            Padding(padding: const EdgeInsets.only(top: 8), child: card), // room for the tape, so it is never cut
            Positioned(top: 0, left: 0, right: 0,
              child: Center(child: Transform.rotate(angle: -.05, child: Container(width: 56, height: 17, color: tape!.withOpacity(.55)))))
          ]);
    return angle == 0 ? w : Transform.rotate(angle: angle, child: w);
  }
}

class PageTitle extends StatelessWidget {
  final String text; final Widget? trailing;
  const PageTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, height: 1.15, fontFamily: serifFor())),
            const SizedBox(height: 2),
            CustomPaint(size: const Size(96, 10), painter: _Squiggle(Theme.of(c).colorScheme.primary)),
          ])),
          if (trailing != null) trailing!,
        ]),
      );
}

class TagChip extends StatelessWidget {
  final String label; final bool selected; final VoidCallback onTap; final IconData? icon;
  const TagChip(this.label, this.selected, this.onTap, {super.key, this.icon});
  @override
  Widget build(BuildContext c) {
    final pr = Theme.of(c).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? pr : (isDark(c) ? P.nightCard : P.paper), borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? pr : (isDark(c) ? Colors.white12 : P.line)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: selected ? Colors.white : null), const SizedBox(width: 6)],
          Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : null)),
        ]),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon; final String text;
  const EmptyState(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext c) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 112, height: 112,
            decoration: BoxDecoration(shape: BoxShape.circle, color: isDark(c) ? P.nightCard : P.creamDeep,
                border: Border.all(color: P.inkSoft.withOpacity(.35), width: 2)),
            child: Icon(icon, size: 48, color: P.inkSoft),
          ),
          const SizedBox(height: 14),
          Text(text, style: const TextStyle(color: P.inkSoft, fontSize: 16)),
          const SizedBox(height: 6),
          CustomPaint(size: const Size(70, 10), painter: _Squiggle(P.inkSoft.withOpacity(.5))),
        ]),
      );
}

/// Tear-off calendar leaf.
class CalendarLeaf extends StatelessWidget {
  final String month, day;
  const CalendarLeaf(this.month, this.day, {super.key});
  @override
  Widget build(BuildContext c) => SizedBox(
        width: 100,
        child: Stack(clipBehavior: Clip.none, children: [
          PaperCard(
            padding: EdgeInsets.zero, radius: 12, angle: -.03,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                height: 30, alignment: Alignment.center,
                decoration: const BoxDecoration(color: P.terracotta, borderRadius: BorderRadius.vertical(top: Radius.circular(11))),
                child: Padding(padding: const EdgeInsets.only(top: 6), child: Text(month, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
              ),
              Padding(padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(day, style: TextStyle(fontSize: 44, fontWeight: FontWeight.w800, fontFamily: serifFor()))),
            ]),
          ),
          for (final x in [26.0, 66.0])
            Positioned(top: -5, left: x, child: Container(width: 8, height: 14, decoration: BoxDecoration(color: P.ink, borderRadius: BorderRadius.circular(4)))),
        ]),
      );
}

/// Round "stamp" check used for daily tasks.
class StampCheck extends StatelessWidget {
  final bool done; final VoidCallback onTap; final double size;
  const StampCheck(this.done, this.onTap, {super.key, this.size = 52});
  @override
  Widget build(BuildContext c) => GestureDetector(
        onTap: onTap,
        child: AnimatedRotation(
          turns: done ? -.03 : 0, duration: const Duration(milliseconds: 250),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250), width: size, height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle, color: done ? P.sage : Colors.transparent,
              border: Border.all(color: done ? P.sage : P.inkSoft.withOpacity(.5), width: 2.4),
            ),
            child: AnimatedScale(scale: done ? 1 : 0, duration: const Duration(milliseconds: 250), curve: Curves.elasticOut,
                child: Icon(Icons.check_rounded, color: Colors.white, size: size * .6)),
          ),
        ),
      );
}

class IconBadge extends StatelessWidget {
  final IconData icon; final Color color;
  const IconBadge(this.icon, this.color, {super.key});
  @override
  Widget build(BuildContext c) => Container(
        width: 38, height: 38,
        decoration: BoxDecoration(color: color.withOpacity(.16), borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: color, size: 21),
      );
}

// ---------- big timer dial (used by all three timer tabs)
class _DialPainter extends CustomPainter {
  final double progress; final Color color, track, face, tick; final bool dark;
  _DialPainter(this.progress, this.color, this.track, this.face, this.tick, this.dark);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero), R = s.shortestSide / 2;
    // soft sticky-note shadow + face
    c.drawCircle(ctr + const Offset(0, 8), R - 6, Paint()..color = Colors.black.withOpacity(dark ? .45 : .16)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    c.drawCircle(ctr, R - 6, Paint()..color = face);
    c.drawCircle(ctr, R - 6, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = tick.withOpacity(.25));
    // ticks
    for (var i = 0; i < 60; i++) {
      final a = i * math.pi / 30 - math.pi / 2, big = i % 5 == 0;
      final r1 = R - 26, r2 = R - (big ? 40 : 34);
      c.drawLine(ctr + Offset(math.cos(a), math.sin(a)) * r1, ctr + Offset(math.cos(a), math.sin(a)) * r2,
          Paint()..color = tick.withOpacity(big ? .55 : .25)..strokeWidth = big ? 2.4 : 1.4..strokeCap = StrokeCap.round);
    }
    // ring
    const w = 14.0;
    final rect = Rect.fromCircle(center: ctr, radius: R - 12);
    c.drawArc(rect, 0, math.pi * 2, false, Paint()..style = PaintingStyle.stroke..strokeWidth = w..color = track);
    final p = progress.clamp(0.0, 1.0);
    if (p > 0) {
      c.drawArc(rect, -math.pi / 2, math.pi * 2 * p, false, Paint()
        ..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round
        ..shader = SweepGradient(startAngle: -math.pi / 2, endAngle: math.pi * 1.5, colors: [color.withOpacity(.55), color], transform: const GradientRotation(0)).createShader(rect));
      final a = -math.pi / 2 + math.pi * 2 * p;
      final e = ctr + Offset(math.cos(a), math.sin(a)) * (R - 12);
      c.drawCircle(e, 11, Paint()..color = color.withOpacity(.25));
      c.drawCircle(e, 7, Paint()..color = Colors.white);
      c.drawCircle(e, 7, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = color);
    }
  }
  @override
  bool shouldRepaint(covariant _DialPainter o) => o.progress != progress || o.color != color || o.dark != dark;
}

/// A big round sticky-note dial with ticks and a glowing progress ring; always centered, scales to the screen.
class TimerDial extends StatelessWidget {
  final double progress; final Color color; final Widget child; final VoidCallback? onTap;
  const TimerDial({super.key, required this.progress, required this.color, required this.child, this.onTap});
  @override
  Widget build(BuildContext c) {
    final dark = isDark(c);
    final side = math.min(MediaQuery.of(c).size.width - 40, 340.0);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: side, height: side + 16,
        child: Stack(alignment: Alignment.bottomCenter, children: [
          CustomPaint(size: Size(side, side), painter: _DialPainter(progress, color, dark ? Colors.white12 : P.line, dark ? P.nightCard : P.paper, dark ? Colors.white : P.ink, dark)),
          Positioned(top: 3, child: Transform.rotate(angle: -.05, child: Container(width: 70, height: 14, color: P.mustard.withOpacity(.6)))),
          SizedBox(width: side, height: side, child: Padding(padding: EdgeInsets.all(side * .2), child: FittedBox(fit: BoxFit.scaleDown, child: child))),
        ]),
      ),
    );
  }
}
