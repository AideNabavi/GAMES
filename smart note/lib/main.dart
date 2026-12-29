import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n.dart';
import 'notif.dart';
import 'store.dart';
import 'theme.dart';
import 'update_checker.dart';
import 'pages/dashboard.dart';
import 'pages/notes_page.dart';
import 'pages/daily_page.dart';
import 'pages/timer_page.dart';
import 'pages/draw_page.dart';
import 'pages/tables_page.dart';
import 'pages/settings_page.dart';
import 'pages/guide_page.dart';

/// true = main navigation bar at the top of the phone screen, false = bottom.
const kNavOnTop = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await store.load(); } catch (e) { debugPrint('store.load error: $e'); }
  try {
    await Notif.init();
    store.rescheduleAll(); // survives reboot / app update
  } catch (e) { debugPrint('notif error: $e'); }
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (_, __) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Smart Notes',
          locale: Locale(store.lang),
          supportedLocales: kLangs.map(Locale.new).toList(),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: store.themeMode,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          home: const Shell(),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  static const _items = <(String, IconData)>[
    ('dashboard', Icons.space_dashboard_rounded),
    ('notes', Icons.sticky_note_2_rounded),
    ('smart', Icons.auto_awesome_rounded),
    ('timer', Icons.alarm_rounded),
    ('draw', Icons.brush_rounded),
    ('tables', Icons.grid_on_rounded),
    ('trash', Icons.delete_rounded),
    ('settings', Icons.settings_rounded),
    ('guide', Icons.menu_book_rounded),
  ];
  static const _phone = [0, 1, 2, 3, 7]; // other sections are opened from the dashboard

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => checkForUpdate(context));
  }

  void go(int n) => setState(() => i = n);

  Widget page() {
    switch (i) {
      case 0: return DashboardPage(onOpen: go);
      case 1: return const NotesPage();
      case 2: return const DailyPage();
      case 3: return const TimerPage();
      case 4: return const DrawPage();
      case 5: return const TablesPage();
      case 6: return const TrashPage();
      case 8: return const GuidePage();
      default: return const SettingsPage();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store, // rebuild labels when language changes
        builder: (context, _) => LayoutBuilder(builder: (context, box) {
          final body = PaperBackground(
            child: SafeArea(
              bottom: false,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(key: ValueKey(i), child: page()),
              ),
            ),
          );
          if (box.maxWidth >= 720) {
            return Scaffold(
              body: Row(children: [
                _Rail(items: _items, sel: i, onTap: go, extended: box.maxWidth >= 1000),
                Expanded(child: body),
              ]),
            );
          }
          final bar = _PaperBar(items: [for (final n in _phone) _items[n]], sel: _phone.indexOf(i), onTap: (n) => go(_phone[n]), top: kNavOnTop);
          if (kNavOnTop) {
            return Scaffold(
              body: PaperBackground(
                child: SafeArea(
                  bottom: false,
                  child: Column(children: [
                    bar,
                    Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: KeyedSubtree(key: ValueKey(i), child: page()))),
                  ]),
                ),
              ),
            );
          }
          return Scaffold(body: body, bottomNavigationBar: bar);
        }),
      );
}

class _PaperBar extends StatelessWidget {
  final List<(String, IconData)> items; final int sel; final void Function(int) onTap; final bool top;
  const _PaperBar({required this.items, required this.sel, required this.onTap, this.top = false});
  @override
  Widget build(BuildContext c) {
    final dark = isDark(c);
    final pr = Theme.of(c).colorScheme.primary;
    return SafeArea(
      top: false, bottom: !top,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, top ? 8 : 0, 14, top ? 0 : 10),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: dark ? P.nightCard : P.paper, borderRadius: BorderRadius.circular(22),
            border: Border.all(color: dark ? Colors.white10 : P.line),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .4 : .12), blurRadius: 14, offset: const Offset(0, 5))],
          ),
          child: Row(children: [
            for (var n = 0; n < items.length; n++)
              Expanded( // equal widths: no large gaps at the sides
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onTap(n),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      decoration: BoxDecoration(color: n == sel ? pr.withOpacity(.16) : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                      child: Icon(items[n].$2, size: 23, color: n == sel ? pr : P.inkSoft),
                    ),
                    const SizedBox(height: 2),
                    Text(t(items[n].$1), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: n == sel ? pr : P.inkSoft, fontWeight: n == sel ? FontWeight.w800 : FontWeight.w500)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  final List<(String, IconData)> items; final int sel; final void Function(int) onTap; final bool extended;
  const _Rail({required this.items, required this.sel, required this.onTap, required this.extended});
  @override
  Widget build(BuildContext c) {
    final pr = Theme.of(c).colorScheme.primary;
    return Container(
      width: extended ? 230 : 86,
      color: isDark(c) ? const Color(0xFF17140F) : P.creamDeep,
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 22),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.edit_note_rounded, size: 36, color: pr),
              if (extended) ...[const SizedBox(width: 8), Text('Smart Notes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: serifFor()))],
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 10), children: [
              for (var n = 0; n < items.length; n++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Tooltip(
                    message: t(items[n].$1),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onTap(n),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
                        decoration: BoxDecoration(color: n == sel ? pr.withOpacity(.16) : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                        child: Row(mainAxisAlignment: extended ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
                          Icon(items[n].$2, color: n == sel ? pr : P.inkSoft),
                          if (extended) ...[const SizedBox(width: 12), Expanded(child: Text(t(items[n].$1), style: TextStyle(fontWeight: FontWeight.w600, color: n == sel ? pr : null)))],
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
