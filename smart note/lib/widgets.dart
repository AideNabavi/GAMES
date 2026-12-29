import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'l10n.dart';
import 'store.dart';
import 'theme.dart';

/// Built-in alarm sounds: android/app/src/main/res/raw/ (alarm1.mp3, alarm2.mp3 ...)
const kSounds = ['', 'alarm1', 'alarm2', 'alarm3'];

String two(int n) => n.toString().padLeft(2, '0');
String fmtTime(int h, int m) => lz('${two(h)}:${two(m)}');

const _jalaliFa = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
const _jalaliEn = ['Farvardin', 'Ordibehesht', 'Khordad', 'Tir', 'Mordad', 'Shahrivar', 'Mehr', 'Aban', 'Azar', 'Dey', 'Bahman', 'Esfand'];
const _hijriAr = ['محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'];
const _hijriFa = ['محرم', 'صفر', 'ربیع‌الاول', 'ربیع‌الثانی', 'جمادی‌الاول', 'جمادی‌الثانی', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذی‌القعده', 'ذی‌الحجه'];
const _hijriEn = ['Muharram', 'Safar', 'Rabi I', 'Rabi II', 'Jumada I', 'Jumada II', 'Rajab', 'Sha’ban', 'Ramadan', 'Shawwal', 'Dhu al-Qi’dah', 'Dhu al-Hijjah'];

/// Dates are stored as Gregorian; shown in the calendar chosen in Settings, with the digits of the chosen language.
String fmtDate(DateTime d) {
  switch (store.cal) {
    case 'jalali':
      final j = Jalali.fromDateTime(d);
      return lz('${j.year}/${two(j.month)}/${two(j.day)}');
    case 'hijri':
      final h = HijriCalendar.fromDate(d);
      return lz('${h.hYear}/${two(h.hMonth)}/${two(h.hDay)}');
    default:
      return lz('${d.year}/${two(d.month)}/${two(d.day)}');
  }
}

String dayNumber(DateTime d) {
  switch (store.cal) {
    case 'jalali': return lz(Jalali.fromDateTime(d).day);
    case 'hijri': return lz(HijriCalendar.fromDate(d).hDay);
    default: return lz(d.day);
  }
}

String monthName(BuildContext c, DateTime d) {
  switch (store.cal) {
    case 'jalali':
      final m = Jalali.fromDateTime(d).month - 1;
      return (store.lang == 'fa' || store.lang == 'ar') ? _jalaliFa[m] : _jalaliEn[m];
    case 'hijri':
      final m = HijriCalendar.fromDate(d).hMonth - 1;
      return store.lang == 'ar' ? _hijriAr[m] : store.lang == 'fa' ? _hijriFa[m] : _hijriEn[m];
    default:
      return lz(MaterialLocalizations.of(c).formatMonthYear(d));
  }
}

class Narrow extends StatelessWidget {
  final Widget child;
  const Narrow(this.child, {super.key});
  @override
  Widget build(BuildContext c) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child));
}

/// Centers [child] in the middle of the available space, and scrolls if it does not fit.
class CenterScroll extends StatelessWidget {
  final Widget child;
  const CenterScroll(this.child, {super.key});
  @override
  Widget build(BuildContext c) => LayoutBuilder(
        builder: (c, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight, minWidth: box.maxWidth),
            child: Center(child: Padding(padding: const EdgeInsets.all(16), child: child)),
          ),
        ),
      );
}

Future<bool> askPin(BuildContext context) async {
  final create = store.pinHash.isEmpty;
  final ctl = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.lock_outline),
      title: Text(create ? '${t('lock')} (${lz(10)})' : t('lock')),
      content: TextField(
        controller: ctl, autofocus: true, obscureText: true, maxLength: 10,
        textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, letterSpacing: 4),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: Text(t('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(d, ctl.text.length == 10), child: Text(t('ok'))),
      ],
    ),
  );
  if (ok != true) return false;
  if (create) { await store.setPin(ctl.text); return true; }
  return store.unlock(ctl.text);
}

/// text=false -> pastel paper colors, text=true -> ink colors
Future<int?> pickColor(BuildContext context, {bool text = false}) {
  final colors = text
      ? const [P.ink, Colors.black, Colors.white, P.terracotta, P.sage, P.sky, Color(0xFF7B4FA0), Color(0xFF8B5E3C)]
      : kPastels;
  return showDialog<int>(
    context: context,
    builder: (d) => AlertDialog(
      content: Wrap(spacing: 12, runSpacing: 12, children: [
        InkWell(onTap: () => Navigator.pop(d, 0), child: const CircleAvatar(radius: 20, child: Icon(Icons.format_color_reset))),
        for (final c in colors)
          InkWell(
            onTap: () => Navigator.pop(d, c.value),
            child: Container(width: 40, height: 40, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: P.inkSoft.withOpacity(.4)))),
          ),
      ]),
    ),
  );
}

Future<bool> confirm(BuildContext context, String msg) async =>
    await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(content: Text(msg), actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: Text(t('no'))),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(t('yes'))),
      ]),
    ) ?? false;

// ---------------------------------------------------------------- color wheel
class _WheelPainter extends CustomPainter {
  final double value; final Offset? mark;
  _WheelPainter(this.value, this.mark);
  @override
  void paint(Canvas c, Size s) {
    final r = s.shortestSide / 2, ctr = s.center(Offset.zero);
    final rect = Rect.fromCircle(center: ctr, radius: r);
    c.drawCircle(ctr, r, Paint()..shader = SweepGradient(colors: [for (var h = 0; h <= 360; h += 30) HSVColor.fromAHSV(1, h % 360.0, 1, 1).toColor()]).createShader(rect));
    c.drawCircle(ctr, r, Paint()..shader = const RadialGradient(colors: [Colors.white, Color(0x00FFFFFF)]).createShader(rect));
    c.drawCircle(ctr, r, Paint()..color = Colors.black.withOpacity(1 - value));
    c.drawCircle(ctr, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.black26);
    if (mark != null) {
      c.drawCircle(mark!, 11, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = Colors.white);
      c.drawCircle(mark!, 11, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.black54);
    }
  }
  @override
  bool shouldRepaint(covariant _WheelPainter o) => o.value != value || o.mark != mark;
}

/// Round palette with every colour (hue around, saturation to the centre) and a brightness slider.
Future<Color?> pickWheelColor(BuildContext context, Color initial) {
  var hsv = HSVColor.fromColor(initial);
  const size = 250.0;
  return showDialog<Color>(
    context: context,
    builder: (d) => StatefulBuilder(builder: (d, set) {
      const r = size / 2;
      final ang = hsv.hue * math.pi / 180;
      final mark = Offset(r + math.cos(ang) * hsv.saturation * r, r + math.sin(ang) * hsv.saturation * r);
      void pick(Offset o) {
        final v = o - const Offset(r, r);
        var h = math.atan2(v.dy, v.dx) * 180 / math.pi;
        if (h < 0) h += 360;
        set(() => hsv = hsv.withHue(h % 360).withSaturation((v.distance / r).clamp(0.0, 1.0)));
      }
      return AlertDialog(
        title: Text(t('colors')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onPanDown: (e) => pick(e.localPosition), onPanUpdate: (e) => pick(e.localPosition),
            child: SizedBox(width: size, height: size, child: CustomPaint(painter: _WheelPainter(hsv.value, mark))),
          ),
          const SizedBox(height: 10),
          Slider(value: hsv.value, onChanged: (v) => set(() => hsv = hsv.withValue(v))),
          Container(width: 64, height: 30, decoration: BoxDecoration(color: hsv.toColor(), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black26))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(d, hsv.toColor()), child: Text(t('ok'))),
        ],
      );
    }),
  );
}

// ---------------------------------------------------------------- alarm sound picker
String soundLabel(String? s) {
  if (s == null || s.isEmpty) return '🔔 ${t('defSound')}';
  if (kSounds.contains(s)) return '🎵 $s';
  return '🎵 ${s.split(Platform.pathSeparator).last}';
}

/// Dropdown: default, built-in sounds, current custom file, and "From phone…" as the last option.
class SoundPicker extends StatelessWidget {
  final String? value; final ValueChanged<String?> onChanged;
  const SoundPicker({super.key, required this.value, required this.onChanged});

  Future<void> _fromPhone() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.audio);
    final p = r?.files.single.path;
    if (p == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final f = await File(p).copy('${dir.path}/snd_${newId()}_${p.split(Platform.pathSeparator).last}');
    onChanged(f.path);
  }

  @override
  Widget build(BuildContext c) {
    final custom = value != null && value!.isNotEmpty && !kSounds.contains(value);
    return DropdownButton<String>(
      value: value ?? '', isExpanded: true,
      items: [
        for (final s in kSounds) DropdownMenuItem(value: s, child: Text(soundLabel(s))),
        if (custom) DropdownMenuItem(value: value!, child: Text(soundLabel(value), overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: '__pick__', child: Text('📂 ${t('fromPhone')}')),
      ],
      onChanged: (v) {
        if (v == '__pick__') { _fromPhone(); return; }
        onChanged((v ?? '').isEmpty ? null : v);
      },
    );
  }
}

/// Rebuilds its child on every frame, so rings move smoothly.
class Live extends StatefulWidget {
  final WidgetBuilder builder;
  const Live(this.builder, {super.key});
  @override
  State<Live> createState() => _LiveState();
}

class _LiveState extends State<Live> with SingleTickerProviderStateMixin {
  late final Ticker ticker = createTicker((_) => setState(() {}))..start();
  @override
  void initState() { super.initState(); ticker; }
  @override
  void dispose() { ticker.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) => widget.builder(c);
}

/// A toolbar button that shows its label as a tooltip and is tinted when active.
class ToolButton extends StatelessWidget {
  final IconData icon; final VoidCallback? onTap; final bool on; final String? tip;
  const ToolButton(this.icon, this.onTap, {super.key, this.on = false, this.tip});
  @override
  Widget build(BuildContext c) {
    final pr = Theme.of(c).colorScheme.primary;
    return IconButton(
      icon: Icon(icon, color: on ? pr : null), tooltip: tip, onPressed: onTap, visualDensity: VisualDensity.compact,
      style: on ? IconButton.styleFrom(backgroundColor: pr.withOpacity(.15)) : null,
    );
  }
}

/// Main toolbar row; the tools of the chosen group open in a second row below it.
class Toolbar extends StatelessWidget {
  final List<Widget> main, sub;
  const Toolbar(this.main, this.sub, {super.key});
  Widget _row(List<Widget> w) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: w));
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: PaperCard(
          radius: 18, fold: false, padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 180),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _row(main),
              if (sub.isNotEmpty) ...[const Divider(height: 1), _row(sub)],
            ]),
          ),
        ),
      );
}
