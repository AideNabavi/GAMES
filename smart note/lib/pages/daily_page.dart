import 'package:flutter/material.dart';
import '../l10n.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'notes_page.dart';

int streakOf(Daily d) {
  var day = DateTime.now();
  if (!d.done.contains(dayKey(day))) day = day.subtract(const Duration(days: 1));
  var n = 0;
  for (var i = 0; i < 400; i++) {
    if (!d.days.contains(day.weekday)) { day = day.subtract(const Duration(days: 1)); continue; }
    if (!d.done.contains(dayKey(day))) break;
    n++;
    day = day.subtract(const Duration(days: 1));
  }
  return n;
}

/// Create / edit a scheduled note (alarm=false) or a wake-up alarm (alarm=true).
/// For a new scheduled note the note page opens right after saving.
Future<void> editDaily(BuildContext context, {Daily? d, required bool alarm}) async {
  final isNew = d == null;
  final item = d ?? (Daily(newId())..alarm = alarm);
  final title = TextEditingController(text: item.title);
  final order = store.lang == 'fa' ? [6, 7, 1, 2, 3, 4, 5] : [1, 2, 3, 4, 5, 6, 7];
  final seen = <String>{};
  final notes = store.notes.where((n) => !n.trashed && !n.isPaint && seen.add(n.id)).toList(); // unique ids only (dropdown needs exactly one item per value)
  var link = item.noteId != null && notes.any((n) => n.id == item.noteId) ? item.noteId! : '';
  final saved = await showDialog<bool>(
    context: context,
    builder: (dc) => StatefulBuilder(builder: (dc, set) {
      final names = MaterialLocalizations.of(dc).narrowWeekdays; // index 0 = Sunday
      return AlertDialog(
        icon: Icon(alarm ? Icons.alarm_rounded : Icons.auto_awesome_rounded),
        title: Text(alarm ? t('alarm') : t('schedule')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: InputDecoration(labelText: t(alarm ? 'alarm' : 'noteName'))),
            if (!alarm) ...[
              const SizedBox(height: 12),
              DropdownButton<String>(
                value: link, isExpanded: true,
                items: [
                  DropdownMenuItem(value: '', child: Text('✚ ${t('newNote')}')),
                  for (final n in notes) DropdownMenuItem(value: n.id, child: Text(n.title.isEmpty ? '—' : n.title, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => set(() => link = v ?? ''),
              ),
            ],
            const SizedBox(height: 14),
            OutlinedButton(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10)),
              child: Text(fmtTime(item.hour, item.minute), style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, fontFamily: serifFor())),
              onPressed: () async {
                final r = await showTimePicker(context: dc, initialTime: TimeOfDay(hour: item.hour, minute: item.minute));
                if (r != null) set(() { item.hour = r.hour; item.minute = r.minute; });
              },
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 4, children: [
              for (final w in order)
                FilterChip(
                  label: Text(names[w % 7]), selected: item.days.contains(w), showCheckmark: false,
                  onSelected: (v) => set(() => v ? item.days.add(w) : item.days.remove(w)),
                ),
            ]),
            const SizedBox(height: 8),
            SoundPicker(value: item.sound, onChanged: (v) => set(() => item.sound = v)), // last option = pick from the phone
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dc, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dc, true), child: Text(t('save'))),
        ],
      );
    }),
  );
  if (saved != true) return;
  item.title = title.text;
  Note? note;
  // a separate variable: changing [link] while the dialog is closing breaks its dropdown
  var linkId = link;
  if (!alarm) {
    if (linkId.isEmpty) {
      note = Note(newId())..title = item.title..smart = true..color = kPastels[int.parse(item.id) % kPastels.length].value;
      await store.upsertNote(note);
      linkId = note.id;
    }
    item.noteId = linkId;
  }
  await store.upsertDaily(item);
  // after saving, the note page opens (new schedules only)
  if (!alarm && isNew && note != null && context.mounted) {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditor(note!)));
  }
}

/// Last 7 days as small dots: green done, red missed, grey not scheduled.
class WeekDots extends StatelessWidget {
  final Daily d;
  const WeekDots(this.d, {super.key});
  @override
  Widget build(BuildContext c) {
    final today = DateTime.now();
    final start = DateTime(d.created.year, d.created.month, d.created.day);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 6; i >= 0; i--)
        Builder(builder: (_) {
          final day = DateTime(today.year, today.month, today.day - i);
          final done = d.done.contains(dayKey(day));
          final missed = !done && i > 0 && d.days.contains(day.weekday) && !day.isBefore(start);
          return Container(
            width: 14, height: 14, margin: const EdgeInsets.only(right: 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? P.sage : (missed ? P.terracotta.withOpacity(.85) : P.line),
            ),
          );
        }),
    ]);
  }
}

class DailyPage extends StatelessWidget {
  const DailyPage({super.key});

  void history(BuildContext c, Daily d) {
    final today = DateTime.now();
    final start = DateTime(d.created.year, d.created.month, d.created.day);
    final days = <DateTime>[];
    for (var i = 0; i < 90; i++) {
      final day = DateTime(today.year, today.month, today.day - i);
      if (day.isBefore(start)) break;
      days.add(day);
    }
    showModalBottomSheet(
      context: c, isScrollControlled: true, showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(d.title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontFamily: serifFor())),
          Text('🔥 ${lz(streakOf(d))}', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final day in days)
                  Builder(builder: (_) {
                    final done = d.done.contains(dayKey(day));
                    final scheduled = d.days.contains(day.weekday);
                    final isToday = dayKey(day) == dayKey(today);
                    final color = done ? P.sage : (scheduled && !isToday ? P.terracotta : P.inkSoft.withOpacity(.4));
                    final s = fmtDate(day);
                    return Container(
                      width: 66, padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(color: color.withOpacity(.12), border: Border.all(color: color, width: 1.5), borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        Icon(done ? Icons.check_circle_rounded : (scheduled && !isToday ? Icons.cancel_rounded : Icons.remove_rounded), color: color),
                        Text(s.substring(s.indexOf('/') + 1), style: const TextStyle(fontSize: 11)),
                      ]),
                    );
                  }),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (c, _) {
          final list = store.liveDailies.where((d) => !d.alarm).toList();
          return Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: FloatingActionButton(onPressed: () => editDaily(c, alarm: false), child: const Icon(Icons.add_rounded)),
            body: Column(children: [
              PageTitle(t('smart')),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(Icons.auto_awesome_rounded, t('empty'))
                    : Narrow(ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
                        for (final d in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: PaperCard(
                              tape: d.enabled ? P.sage : P.inkSoft,
                              color: isDark(c) ? null : Color.alphaBlend(kPastels[int.parse(d.id) % kPastels.length].withOpacity(.55), P.paper),
                              onTap: () { final n = store.noteById(d.noteId); n == null || n.trashed ? history(c, d) : openNote(c, n); },
                              onLongPress: () => editDaily(c, d: d, alarm: false),
                              child: Row(children: [
                                StampCheck(d.doneToday, () => store.toggleToday(d)),
                                const SizedBox(width: 14),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(d.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, fontFamily: serifFor(), decoration: d.doneToday ? TextDecoration.lineThrough : null)),
                                  const SizedBox(height: 2),
                                  Row(children: [
                                    const Icon(Icons.schedule_rounded, size: 15, color: P.inkSoft), const SizedBox(width: 4),
                                    Text(fmtTime(d.hour, d.minute), style: const TextStyle(color: P.inkSoft, fontWeight: FontWeight.w600)),
                                    const SizedBox(width: 10),
                                    Text('🔥 ${lz(streakOf(d))}'),
                                  ]),
                                  const SizedBox(height: 8),
                                  WeekDots(d),
                                ])),
                                Column(children: [
                                  Switch(value: d.enabled, onChanged: (v) { d.enabled = v; store.upsertDaily(d); }),
                                  Row(mainAxisSize: MainAxisSize.min, children: [
                                    InkWell(onTap: () => history(c, d), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.insights_rounded, color: P.inkSoft))),
                                    InkWell(onTap: () => editDaily(c, d: d, alarm: false), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.edit_calendar_rounded, color: P.inkSoft))),
                                    InkWell(onTap: () => store.removeDaily(d), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.delete_outline_rounded, color: P.inkSoft))),
                                  ]),
                                ]),
                              ]),
                            ),
                          ),
                      ])),
              ),
            ]),
          );
        },
      );
}
