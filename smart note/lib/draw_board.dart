import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'l10n.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

const _pens = [ // name, width, opacity, icon
  ('pen', 3.0, 1.0, Icons.edit),
  ('marker', 8.0, .8, Icons.border_color),
  ('pencil', 2.0, .6, Icons.create),
  ('brush', 14.0, .9, Icons.brush),
  ('highlighter', 20.0, .3, Icons.highlight),
];
// index = Stroke.shape
const _shapes = [Icons.gesture_rounded, Icons.horizontal_rule_rounded, Icons.crop_square_rounded, Icons.circle_outlined,
  Icons.change_history_rounded, Icons.arrow_right_alt_rounded, Icons.diamond_outlined, Icons.star_border_rounded, Icons.hexagon_outlined];
const _colors = [Colors.black, P.terracotta, P.mustard, P.sage, P.sky];

Path _polygon(Rect r, int n, {double inner = 1}) {
  final path = Path();
  final count = inner == 1 ? n : n * 2;
  for (var i = 0; i < count; i++) {
    final a = -math.pi / 2 + 2 * math.pi * i / count, k = i.isOdd ? inner : 1.0;
    final o = r.center + Offset(math.cos(a) * r.width / 2 * k, math.sin(a) * r.height / 2 * k);
    i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
  }
  return path..close();
}

class DrawingPainter extends CustomPainter {
  final Drawing d;
  DrawingPainter(this.d);
  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..color = Color(d.bg));
    final line = Paint()..color = P.inkSoft.withOpacity(.25)..strokeWidth = 1;
    if (d.paper >= 1) { for (var y = 32.0; y < s.height; y += 32) { c.drawLine(Offset(0, y), Offset(s.width, y), line); } }
    if (d.paper == 2) { for (var x = 32.0; x < s.width; x += 32) { c.drawLine(Offset(x, 0), Offset(x, s.height), line); } }
    c.saveLayer(Offset.zero & s, Paint()); // so the eraser removes strokes only, not the paper
    for (final st in d.strokes) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = st.square ? StrokeCap.square : StrokeCap.round
        ..strokeWidth = st.width
        ..color = Color(st.color);
      if (st.erase) p.blendMode = BlendMode.clear;
      final a = st.p.first, b = st.p.last, r = Rect.fromPoints(a, b);
      switch (st.shape) {
        case 1: c.drawLine(a, b, p); break;
        case 2: c.drawRect(r, p); break;
        case 3: c.drawOval(r, p); break;
        case 4: c.drawPath(Path()..moveTo(r.center.dx, r.top)..lineTo(r.right, r.bottom)..lineTo(r.left, r.bottom)..close(), p); break;
        case 5:
          final angle = (b - a).direction;
          c.drawLine(a, b, p);
          for (final side in [-.5, .5]) { c.drawLine(b, b - Offset.fromDirection(angle + side, 18), p); }
          break;
        case 6: c.drawPath(_polygon(r, 4), p); break;
        case 7: c.drawPath(_polygon(r, 5, inner: .45), p); break;
        case 8: c.drawPath(_polygon(r, 6), p); break;
        default:
          if (st.p.length == 1) {
            c.drawPoints(ui.PointMode.points, st.p, p);
          } else {
            final path = Path()..moveTo(a.dx, a.dy);
            for (final o in st.p.skip(1)) { path.lineTo(o.dx, o.dy); }
            c.drawPath(path, p);
          }
      }
    }
    c.restore();
  }
  @override
  bool shouldRepaint(covariant DrawingPainter old) => true;
}

/// Read-only preview, exactly as drawn (same paper, background and proportions).
class DrawingView extends StatelessWidget {
  final Drawing d;
  const DrawingView(this.d, {super.key});
  @override
  Widget build(BuildContext c) => d.w <= 0
      ? const SizedBox()
      : FittedBox(fit: BoxFit.contain, child: SizedBox(width: d.w, height: d.h, child: CustomPaint(painter: DrawingPainter(d))));
}

/// The drawing editor. Every stroke and change is saved to [note] immediately.
class DrawBoard extends StatefulWidget {
  final Note note;
  final VoidCallback onDelete;
  final void Function(int page)? onPageType; // set inside the note editor
  const DrawBoard(this.note, {super.key, required this.onDelete, this.onPageType});
  @override
  State<DrawBoard> createState() => _DrawBoardState();
}

class _DrawBoardState extends State<DrawBoard> {
  late final Drawing d = widget.note.draw ??= Drawing();
  final undone = <Stroke>[];
  final boundary = GlobalKey();
  String group = ''; // which second toolbar row is open
  int pen = 0, shape = 0;
  bool eraser = false;
  double scale = 1;
  Color color = Colors.black;
  int? pointer;
  Size area = Size.zero;

  void save() {
    if (d.strokes.isEmpty && !store.notes.contains(widget.note)) return; // nothing drawn yet
    store.upsertNote(widget.note);
  }

  void change(VoidCallback f) { setState(f); save(); }
  void toggle(String g) => setState(() => group = group == g ? '' : g);

  void down(PointerDownEvent e) {
    if (pointer != null) return;
    pointer = e.pointer;
    if (d.w <= 0) { d.w = area.width; d.h = area.height; }
    final k = _pens[pen];
    final st = eraser
        ? Stroke(0xFF000000, 24 * scale, 0, [e.localPosition], erase: true)
        : Stroke(color.withOpacity(k.$3).value, k.$2 * scale, shape, [e.localPosition], square: k.$1 == 'highlighter');
    if (st.shape != 0) st.p.add(e.localPosition);
    setState(() { d.strokes.add(st); undone.clear(); });
  }

  void move(PointerMoveEvent e) {
    if (e.pointer != pointer || d.strokes.isEmpty) return;
    final s = d.strokes.last;
    setState(() { if (s.shape == 0) { s.p.add(e.localPosition); } else { s.p[1] = e.localPosition; } });
  }

  void up(PointerEvent e) {
    if (e.pointer != pointer) return;
    pointer = null;
    save();
  }

  Future<void> share() async {
    final b = boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final dir = await getTemporaryDirectory();
    final f = await File('${dir.path}/drawing.png').writeAsBytes(bytes);
    await Share.shareXFiles([XFile(f.path)]);
  }

  Widget dot(Color c, bool on, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(width: on ? 30 : 24, height: on ? 30 : 24, margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: on ? P.terracotta : Colors.white, width: 2))),
      );

  Widget chip(String key, bool on, VoidCallback f) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6), child: TagChip(t(key), on, f));

  List<Widget> sub() {
    switch (group) {
      case 'page':
        return [
          for (final (i, k) in const ['blank', 'lined', 'grid'].indexed) chip(k, d.paper == i, () => change(() => d.paper = i)),
          ToolButton(Icons.format_color_fill_rounded, () async {
            final c = await pickWheelColor(context, Color(d.bg));
            if (c != null) change(() => d.bg = c.value);
          }, tip: t('bgColor')),
          if (widget.onPageType != null) ...[
            chip('write', false, () => widget.onPageType!(1)),
            chip('checklist', false, () => widget.onPageType!(3)),
          ],
        ];
      case 'pen':
        return [
          for (var i = 0; i < _pens.length; i++)
            ToolButton(_pens[i].$4, () => setState(() { pen = i; eraser = false; }), on: pen == i && !eraser, tip: t(_pens[i].$1)),
          SizedBox(width: 120, child: Slider(min: .5, max: 3, value: scale, onChanged: (v) => setState(() => scale = v))),
        ];
      case 'shape':
        return [
          for (var i = 0; i < _shapes.length; i++)
            ToolButton(_shapes[i], () => setState(() { shape = i; eraser = false; }), on: shape == i && !eraser),
        ];
      case 'erase':
        return [
          chip('eraser', eraser, () => setState(() => eraser = true)),
          chip('clearPage', false, () async {
            if (await confirm(context, '${t('clearPage')}?')) change(() { d.strokes.clear(); undone.clear(); });
          }),
        ];
      case 'color':
        return [
          for (final c in _colors) dot(c, color == c, () => setState(() { color = c; eraser = false; })),
          ToolButton(Icons.palette_rounded, () async {
            final c = await pickWheelColor(context, color);
            if (c != null) setState(() { color = c; eraser = false; });
          }, tip: t('colors')),
        ];
      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Toolbar([
          ToolButton(Icons.description_outlined, () => toggle('page'), on: group == 'page', tip: t('pageType')),
          ToolButton(_pens[pen].$4, () { eraser = false; toggle('pen'); }, on: group == 'pen', tip: t('pens')),
          ToolButton(_shapes[shape], () { eraser = false; toggle('shape'); }, on: group == 'shape', tip: t('shapes')),
          ToolButton(Icons.cleaning_services_rounded, () => toggle('erase'), on: eraser || group == 'erase', tip: t('eraser')),
          ToolButton(Icons.color_lens_rounded, () => toggle('color'), on: group == 'color', tip: t('colors')),
          ToolButton(Icons.undo_rounded, d.strokes.isEmpty ? null : () => change(() => undone.add(d.strokes.removeLast())), tip: t('undo')),
          ToolButton(Icons.redo_rounded, undone.isEmpty ? null : () => change(() => d.strokes.add(undone.removeLast())), tip: t('redo')),
          ToolButton(Icons.delete_outline_rounded, widget.onDelete, tip: t('delete')),
          ToolButton(Icons.ios_share_rounded, share),
        ], sub()),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: LayoutBuilder(builder: (c, box) {
              area = box.biggest;
              final w = d.w > 0 ? d.w : area.width, h = d.h > 0 ? d.h : area.height;
              return Center(
                child: FittedBox(
                  child: SizedBox(
                    width: w, height: h,
                    child: Listener(
                      onPointerDown: down, onPointerMove: move, onPointerUp: up, onPointerCancel: up,
                      child: RepaintBoundary(key: boundary, child: CustomPaint(painter: DrawingPainter(d), size: Size(w, h))),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ]);
}
