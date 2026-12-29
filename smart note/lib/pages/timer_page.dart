import 'package:flutter/cupertino.dart' show CupertinoTimerPicker, CupertinoTimerPickerMode;
import 'package:flutter/material.dart';
import '../l10n.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'daily_page.dart';

final _watch = Stopwatch(); // kept here so it keeps running when you leave the page
final _laps = <Duration>[];

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});
  static int startTab = 0;
  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  late int tab = TimerPage.startTab;
  @override
  Widget build(BuildContext context) => Column(children: [
        PageTitle(t('timer')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              TagChip(t('alarm'), tab == 0, () => setState(() => tab = TimerPage.startTab = 0), icon: Icons.alarm_rounded),
              TagChip(t('countdown'), tab == 1, () => setState(() => tab = TimerPage.startTab = 1), icon: Icons.hourglass_bottom_rounded),
              TagChip(t('stopwatch'), tab == 2, () => setState(() => tab = TimerPage.startTab = 2), icon: Icons.timer_outlined),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(child: IndexedStack(index: tab, children: const [_Alarms(), _Countdown(), _Stopwatch()])), // keeps a running timer alive when switching tabs
      ]);
}

String _fmt(Duration d, {bool ms = false}) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  final base = '${h > 0 ? '${two(h)}:' : ''}${two(m)}:${two(s)}';
  return lz(ms ? '$base.${two((d.inMilliseconds % 1000) ~/ 10)}' : base);
}

DateTime? _nextAlarm(List<Daily> list) {
  final now = DateTime.now();
  DateTime? best;
  for (final d in list.where((d) => d.enabled)) {
    for (var i = 0; i < 8; i++) {
      final day = now.add(Duration(days: i));
      if (!d.days.contains(day.weekday)) continue;
      final at = DateTime(day.year, day.month, day.day, d.hour, d.minute);
      if (at.isAfter(now)) { if (best == null || at.isBefore(best)) best = at; break; }
    }
  }
  return best;
}

class _Alarms extends StatelessWidget {
  const _Alarms();
  @override
  Widget build(BuildContext c) => ListenableBuilder(
        listenable: store,
        builder: (c, _) {
          final list = store.liveDailies.where((d) => d.alarm).toList();
          final pr = Theme.of(c).colorScheme.primary;
          return Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: FloatingActionButton(onPressed: () => editDaily(c, alarm: true), child: const Icon(Icons.add_alarm_rounded)),
            body: CenterScroll(Narrow(Column(mainAxisSize: MainAxisSize.min, children: [
              Live((c) {
                final next = _nextAlarm(list);
                final left = next?.difference(DateTime.now());
                return TimerDial(
                  // the ring fills up during the last 24 hours before the alarm
                  progress: left == null ? 0 : 1 - left.inMilliseconds / const Duration(hours: 24).inMilliseconds,
                  color: pr, onTap: () => editDaily(c, alarm: true),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(next == null ? Icons.alarm_off_rounded : Icons.alarm_on_rounded, size: 34, color: P.inkSoft),
                    Text(left == null ? '--:--' : _fmt(left), style: TextStyle(fontSize: 54, fontWeight: FontWeight.w800, height: 1.1, fontFamily: serifFor())),
                    Text(next == null ? t('noAlarm') : '${t('remaining')} • ${fmtTime(next.hour, next.minute)}', style: const TextStyle(color: P.inkSoft, fontSize: 16)),
                  ]),
                );
              }),
              const SizedBox(height: 20),
              for (final (i, d) in list.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PaperCard(
                    color: Color.alphaBlend(kPastels[i % kPastels.length].withOpacity(isDark(c) ? .15 : .9), isDark(c) ? P.nightCard : P.paper),
                    tape: d.enabled ? P.mustard : P.inkSoft,
                    onTap: () => editDaily(c, d: d, alarm: true),
                    child: Row(children: [
                      Text(fmtTime(d.hour, d.minute), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, fontFamily: serifFor())),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(d.title.isEmpty ? '—' : d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(d.days.length == 7 ? t('daily') : d.days.map((w) => MaterialLocalizations.of(c).narrowWeekdays[w % 7]).join(' '),
                            style: const TextStyle(fontWeight: FontWeight.w700, color: P.terracotta)),
                      ])),
                      Switch(value: d.enabled, onChanged: (v) { d.enabled = v; store.upsertDaily(d); }),
                      IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () => store.removeDaily(d)),
                    ]),
                  ),
                ),
              const SizedBox(height: 70),
            ]))),
          );
        },
      );
}

class _Countdown extends StatefulWidget {
  const _Countdown();
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Duration pick = const Duration(minutes: 5);

  Future<void> editPick() async {
    var tmp = pick;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(t('setTime')),
        content: SizedBox(height: 180, width: 300, child: CupertinoTimerPicker(mode: CupertinoTimerPickerMode.hms, initialTimerDuration: pick, onTimerDurationChanged: (v) => tmp = v)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(t('ok'))),
        ],
      ),
    );
    if (ok == true && tmp > Duration.zero) setState(() => pick = tmp);
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        final pr = Theme.of(context).colorScheme.primary;
        final left = store.cdLeft;
        final running = left > Duration.zero;
        return CenterScroll(Column(mainAxisSize: MainAxisSize.min, children: [
          TimerDial(
            progress: running ? 1 - left.inMilliseconds / store.cdTotal : 0, // fills up smoothly
            color: pr, onTap: running ? null : editPick,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(running ? Icons.hourglass_bottom_rounded : Icons.edit_rounded, size: 30, color: P.inkSoft),
              Text(_fmt(running ? left : pick), style: TextStyle(fontSize: 64, fontWeight: FontWeight.w800, height: 1.1, fontFamily: serifFor())),
              Text(t('countdown'), style: const TextStyle(color: P.inkSoft, fontSize: 16)),
            ]),
          ),
          const SizedBox(height: 24),
          if (!running) ...[
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              for (final m in [1, 5, 10, 15, 30]) TagChip('${lz(m)}′', pick == Duration(minutes: m), () => setState(() => pick = Duration(minutes: m))),
            ]),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16)),
              onPressed: () => store.startCountdown(pick, '⏰ ${t('countdown')}'),
              icon: const Icon(Icons.play_arrow_rounded), label: Text(t('start'), style: const TextStyle(fontSize: 18))),
          ] else
            FilledButton.tonalIcon(onPressed: store.stopCountdown, icon: const Icon(Icons.stop_rounded), label: Text(t('stop'))),
        ]));
      });
}

class _Stopwatch extends StatefulWidget {
  const _Stopwatch();
  @override
  State<_Stopwatch> createState() => _StopwatchState();
}

class _StopwatchState extends State<_Stopwatch> {
  @override
  Widget build(BuildContext context) => Live((context) => CenterScroll(Column(mainAxisSize: MainAxisSize.min, children: [
        TimerDial(
          progress: (_watch.elapsedMilliseconds % 60000) / 60000, color: P.sky,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.timer_outlined, size: 30, color: P.inkSoft),
            Text(_fmt(_watch.elapsed, ms: true), style: TextStyle(fontSize: 50, fontWeight: FontWeight.w800, height: 1.1, fontFamily: serifFor())),
            Text(t('stopwatch'), style: const TextStyle(color: P.inkSoft, fontSize: 16)),
          ]),
        ),
        const SizedBox(height: 24),
        Wrap(spacing: 12, alignment: WrapAlignment.center, children: [
          FilledButton.icon(onPressed: () => setState(() => _watch.isRunning ? _watch.stop() : _watch.start()),
              icon: Icon(_watch.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded), label: Text(_watch.isRunning ? t('stop') : t('start'))),
          OutlinedButton(onPressed: () => setState(() { _watch..stop()..reset(); _laps.clear(); }), child: Text(t('reset'))),
          if (_watch.isRunning) OutlinedButton(onPressed: () => setState(() => _laps.insert(0, _watch.elapsed)), child: const Icon(Icons.flag_rounded)),
        ]),
        const SizedBox(height: 12),
        for (var i = 0; i < _laps.length; i++) Text(lz('#${_laps.length - i}   ${_fmt(_laps[i], ms: true)}'), style: const TextStyle(color: P.inkSoft)),
      ])));
}

/// Compact cards on the dashboard for whichever of the three timers is active.
class ActiveTimers extends StatelessWidget {
  final void Function(int tab) onOpen;
  const ActiveTimers({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: Stream.periodic(const Duration(seconds: 1)),
        builder: (c, _) {
          final next = _nextAlarm(store.liveDailies.where((d) => d.alarm).toList());
          final left = store.cdLeft;
          final rows = <(int, IconData, Color, String, String)>[
            if (next != null) (0, Icons.alarm_rounded, P.terracotta, '${t('alarm')} ${fmtTime(next.hour, next.minute)}', _fmt(next.difference(DateTime.now()))),
            if (left > Duration.zero) (1, Icons.hourglass_bottom_rounded, P.mustard, t('countdown'), _fmt(left)),
            if (_watch.elapsed > Duration.zero) (2, Icons.timer_outlined, P.sky, t('stopwatch'), _fmt(_watch.elapsed)),
          ];
          return Padding(
            padding: EdgeInsets.only(top: rows.isEmpty ? 0 : 14),
            child: Column(children: [
              for (final (tab, icon, color, label, time) in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: PaperCard(
                    fold: false, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), onTap: () => onOpen(tab),
                    child: Row(children: [
                      Icon(icon, color: color, size: 20), const SizedBox(width: 10),
                      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text(time, style: const TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
            ]),
          );
        },
      );
}
