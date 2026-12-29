import 'package:flutter/material.dart';
import '../l10n.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'timer_page.dart';

class DashboardPage extends StatelessWidget {
  final void Function(int)? onOpen;
  const DashboardPage({super.key, this.onOpen});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (c, _) {
          final now = DateTime.now();
          final live = store.notes.where((n) => !n.trashed && !n.archived).length;
          final todays = store.liveDailies.where((d) => !d.alarm && d.enabled && d.days.contains(now.weekday)).toList();
          final done = todays.where((d) => d.doneToday).length;
          final upcoming = store.notes.where((n) => n.remind != null && !n.trashed && n.remind!.isAfter(now)).toList()
            ..sort((a, b) => a.remind!.compareTo(b.remind!));
          final pr = Theme.of(c).colorScheme.primary;

          Widget quick(IconData i, String label, Color col, int dest) => PaperCard(
                color: isDark(c) ? null : Color.alphaBlend(col.withOpacity(.28), P.paper), angle: (dest % 2 == 0 ? -.012 : .012), tape: col, onTap: onOpen == null ? null : () => onOpen!(dest),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(i, size: 32, color: col), const SizedBox(height: 4),
                      Text(label, style: const TextStyle(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                    ]),
                  ),
                ),
              );

          return Narrow(ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            PageTitle(t('dashboard')),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Padding(padding: const EdgeInsets.only(top: 8), child: CalendarLeaf(monthName(c, now), dayNumber(now))),
              const SizedBox(width: 18),
              Expanded(
                child: PaperCard(
                  tape: P.mustard,
                  child: Row(children: [
                    SizedBox(
                      width: 70, height: 70,
                      child: Stack(alignment: Alignment.center, children: [
                        CustomPaint(size: const Size(70, 70), painter: RingPainter(todays.isEmpty ? 0 : done / todays.length, P.sage, P.line, width: 9)),
                        Text(lz('$done/${todays.length}'), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('smart'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, fontFamily: serifFor())),
                      Text('${t('today')} • ${t('notes')}: ${lz(live)}', style: const TextStyle(color: P.inkSoft)),
                    ])),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 18),
            GridView.extent(
              maxCrossAxisExtent: 170, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.25, mainAxisSpacing: 12, crossAxisSpacing: 12,
              children: [
                quick(Icons.delete_rounded, t('trash'), P.terracotta, 6),
                quick(Icons.grid_on_rounded, t('tables'), P.sky, 5),
                quick(Icons.menu_book_rounded, t('guide'), P.mustard, 8),
              ],
            ),
            ActiveTimers(onOpen: (tab) { TimerPage.startTab = tab; onOpen?.call(3); }),
            if (todays.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(4, 22, 4, 8), child: Text(t('today'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: serifFor()))),
              for (final d in todays)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PaperCard(
                    child: Row(children: [
                      StampCheck(d.doneToday, () => store.toggleToday(d), size: 42),
                      const SizedBox(width: 14),
                      Expanded(child: Text(d.title, style: TextStyle(fontWeight: FontWeight.w700, decoration: d.doneToday ? TextDecoration.lineThrough : null))),
                      Text(fmtTime(d.hour, d.minute), style: const TextStyle(color: P.inkSoft)),
                    ]),
                  ),
                ),
            ],
            if (upcoming.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(4, 22, 4, 8), child: Text(t('reminder'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: serifFor()))),
              for (final n in upcoming.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PaperCard(
                    child: Row(children: [
                      IconBadge(Icons.alarm_rounded, pr), const SizedBox(width: 12),
                      Expanded(child: Text(n.title.isEmpty ? n.body : n.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(fmtDate(n.remind!), style: const TextStyle(fontSize: 12, color: P.inkSoft)),
                        Text(fmtTime(n.remind!.hour, n.remind!.minute), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ]),
                  ),
                ),
            ],
          ]));
        },
      );
}
