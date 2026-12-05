import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'defenses.dart';
import 'game.dart';
import 'progress.dart';
import 'terrain.dart';
import 'worlds.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await Progress.init();
  runApp(const CastleDefenseApp());
}

class CastleDefenseApp extends StatelessWidget {
  const CastleDefenseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'دفاع از قلعه',
        theme: ThemeData.dark(useMaterial3: true),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const WorldSelectScreen(),
      );
}

// =====================================================
//  انتخاب دنیا
// =====================================================
class WorldSelectScreen extends StatefulWidget {
  const WorldSelectScreen({super.key});
  @override
  State<WorldSelectScreen> createState() => _WorldSelectScreenState();
}

class _WorldSelectScreenState extends State<WorldSelectScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1B2A3A), Color(0xFF0B1118)])),
        child: SafeArea(
          child: Column(children: [
            const SizedBox(height: 10),
            const Text('دفاع از قلعه',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final w in kWorlds) _worldCard(w),
                    ],
                  ),
                ),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('حالت تست: باز کردن همه مرحله‌ها'),
              Switch(
                  value: Progress.cheat,
                  onChanged: (v) async {
                    await Progress.setCheat(v);
                    setState(() {});
                  }),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _worldCard(WorldData w) {
    final unlocked = Progress.worldUnlocked(w.id);
    final th = w.theme;
    return GestureDetector(
      onTap: unlocked
          ? () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => LevelSelectScreen(world: w.id)));
              setState(() {});
            }
          : null,
      child: Opacity(
        opacity: unlocked ? 1 : 0.55,
        child: Container(
          width: 250,
          height: 210,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [th.tileA, th.tileSide]),
            boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black54)],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('دنیای ${w.id + 1}',
                  style: const TextStyle(
                      color: Colors.black87, fontWeight: FontWeight.w600)),
              Text(w.name,
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(w.subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black87, fontSize: 13)),
              const SizedBox(height: 14),
              if (unlocked)
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.star, color: Color(0xFFF9A825)),
                  Text(' ${Progress.totalStars(w.id)} / ${kLevelsPerWorld * 3}',
                      style: const TextStyle(
                          color: Colors.black, fontWeight: FontWeight.bold)),
                ])
              else
                const Column(children: [
                  Icon(Icons.lock, color: Colors.black87),
                  Text('با گذراندن ۱۰ مرحله از دنیای قبل باز می‌شود',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black87, fontSize: 12)),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
//  انتخاب مرحله
// =====================================================
class LevelSelectScreen extends StatefulWidget {
  final int world;
  const LevelSelectScreen({super.key, required this.world});
  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  @override
  Widget build(BuildContext context) {
    final w = kWorlds[widget.world];
    return Scaffold(
      backgroundColor: w.theme.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(children: [
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back)),
              Text(w.name,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const Spacer(),
              const Icon(Icons.star, color: Color(0xFFFFD54F)),
              Text(' ${Progress.totalStars(widget.world)}'),
              const SizedBox(width: 12),
            ]),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 10,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.15),
              itemCount: kLevelsPerWorld,
              itemBuilder: (_, i) {
                final l = i + 1;
                final ok = Progress.levelUnlocked(widget.world, l);
                final st = Progress.stars(widget.world, l);
                return GestureDetector(
                  onTap: ok
                      ? () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      GameScreen(world: widget.world, level: l)));
                          setState(() {});
                        }
                      : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: ok ? w.theme.tileSide : Colors.black38,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (ok)
                          Text('$l',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold))
                        else
                          const Icon(Icons.lock, size: 16, color: Colors.white54),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          for (int s = 0; s < 3; s++)
                            Icon(Icons.star,
                                size: 11,
                                color: s < st
                                    ? const Color(0xFFFFD54F)
                                    : Colors.white24),
                        ]),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

// =====================================================
//  صفحه‌ی بازی
// =====================================================
class GameScreen extends StatefulWidget {
  final int world, level;
  const GameScreen({super.key, required this.world, required this.level});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late GameEngine g;
  late Ticker _ticker;
  late LoadedLevel _loaded;
  Duration _last = Duration.zero;
  bool _paused = false;
  bool _resultShown = false;
  bool _ready = false; // بوت‌لودر تمام شده؟
  bool _loading = false;
  double _progress = 0;
  String _label = 'در حال آماده‌سازی…';

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  /// بوت‌لودر: همه‌ی زمین را می‌سازد و کش می‌کند، بعد بازی شروع می‌شود
  Future<void> _load(Size size, double dpr) async {
    final r = await TerrainLoader.load(widget.world, widget.level, size, dpr,
        (p, l) {
      if (mounted) {
        setState(() {
          _progress = p;
          _label = l;
        });
      }
    });
    if (!mounted) return;
    setState(() {
      _loaded = r;
      g = GameEngine(r.level, r.terrain);
      _ready = true;
    });
  }

  void _onTick(Duration d) {
    final dt = (d - _last).inMicroseconds / 1e6;
    _last = d;
    if (!_ready || _paused) return;
    g.update(dt);
    if ((g.won || g.lost) && !_resultShown) {
      _resultShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showResult();
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    if (_ready) g.dispose();
    super.dispose();
  }

  void _restart() {
    setState(() {
      g.dispose();
      g = GameEngine(_loaded.level, _loaded.terrain); // زمین از کش، فوری
      _resultShown = false;
      _paused = false;
    });
  }

  Future<void> _showResult() async {
    final win = g.won;
    if (win) await Progress.setStars(widget.world, widget.level, g.stars);
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(win ? 'پیروز شدی! 🎉' : 'قلعه سقوط کرد 💀',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (win)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (int i = 0; i < 3; i++)
                  Icon(Icons.star,
                      size: 38,
                      color: i < g.stars ? const Color(0xFFFFD54F) : Colors.white24),
              ]),
            const SizedBox(height: 14),
            Wrap(spacing: 10, children: [
              if (win && widget.level < kLevelsPerWorld)
                FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).pushReplacement(MaterialPageRoute(
                          builder: (_) => GameScreen(
                              world: widget.world, level: widget.level + 1)));
                    },
                    child: const Text('مرحله بعد')),
              OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _restart();
                  },
                  child: const Text('دوباره')),
              OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  child: const Text('منو')),
            ]),
          ]),
        ),
      ),
    );
  }

  void _pauseMenu() {
    setState(() => _paused = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('توقف', style: TextStyle(fontSize: 22)),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  setState(() => _paused = false);
                },
                child: const Text('ادامه')),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _restart();
                },
                child: const Text('شروع دوباره')),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
                },
                child: const Text('خروج')),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(builder: (context, c) {
        if (!_ready) {
          if (!_loading) {
            _loading = true;
            final size = Size(c.maxWidth, c.maxHeight);
            final dpr = MediaQuery.of(context).devicePixelRatio;
            WidgetsBinding.instance
                .addPostFrameCallback((_) => _load(size, dpr));
          }
          return LoadingView(
              world: kWorlds[widget.world],
              level: widget.level,
              progress: _progress,
              label: _label);
        }
        g.setViewport(Size(c.maxWidth, c.maxHeight));
        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) => g.pan(d.delta.dx),
              onTapUp: (d) => g.tap(d.localPosition),
              child: CustomPaint(painter: GamePainter(g), size: Size.infinite),
            ),
          ),
          SafeArea(
              child: AnimatedBuilder(animation: g, builder: (_, __) => _hud())),
        ]);
      }),
    );
  }

  // ---------------- HUD ----------------
  Widget _chip(IconData icon, Color color, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: Colors.black54, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        ]),
      );

  Widget _hud() {
    final total = g.level.waves.length;
    final waveNo = g.waveActive ? g.waveIndex : min(g.waveIndex + 1, total);
    return Stack(children: [
      // نوار بالا
      Positioned(
        top: 6,
        left: 8,
        right: 8,
        child: Row(children: [
          _roundBtn(Icons.pause, _pauseMenu),
          const SizedBox(width: 8),
          _chip(Icons.monetization_on, const Color(0xFFFFD54F), '${g.gold}'),
          const SizedBox(width: 8),
          _chip(Icons.favorite, Colors.redAccent, '${g.lives}'),
          const SizedBox(width: 8),
          _chip(Icons.flag, Colors.lightBlueAccent, 'موج $waveNo/$total'),
          const SizedBox(width: 8),
          _chip(Icons.public, Colors.white70,
              'دنیا ${widget.world + 1} · مرحله ${widget.level}'),
          const Spacer(),
          _roundBtn(g.speed == 1 ? Icons.fast_forward : Icons.play_arrow,
              () => g.setSpeed(g.speed == 1 ? 2 : 1),
              label: g.speed == 1 ? '۱×' : '۲×'),
        ]),
      ),
      // راهنما
      if (g.time < 7 && g.cameraX == 0)
        Positioned(
          top: 56,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.black54, borderRadius: BorderRadius.circular(16)),
              child: const Text(
                  'نقشه را به چپ و راست بکش · روی پایه‌ها بزن تا برج بسازی',
                  style: TextStyle(fontSize: 13)),
            ),
          ),
        ),
      // دکمه شروع موج
      Positioned(
        right: 12,
        bottom: 10,
        child: (!g.waveActive && g.waveIndex < total && !g.won && !g.lost)
            ? FilledButton.icon(
                onPressed: g.startNextWave,
                icon: const Icon(Icons.play_arrow),
                label: Text('شروع موج ${g.waveIndex + 1}'),
              )
            : const SizedBox.shrink(),
      ),
      // پنل ساخت/ارتقا
      if (g.selected >= 0)
        Positioned(
          bottom: 8,
          left: 190,
          right: 190,
          child: Center(child: _panel()),
        ),
    ]);
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap, {String? label}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
              color: Colors.black54, borderRadius: BorderRadius.circular(17)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ]),
        ),
      );

  Widget _panel() {
    final idx = g.selected;
    final slot = g.level.slots[idx];
    final tower = g.towerAt[idx];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
            color: const Color(0xEE10151C),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white24)),
        child: tower == null ? _buildPanel(idx, slot) : _towerPanel(tower),
      ),
    );
  }

  Widget _buildPanel(int idx, SlotData slot) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(slotName(slot.kind),
            style: const TextStyle(fontSize: 12, color: Colors.white70)),
      ),
      for (final k in DefenseKind.values) _buildBtn(k, idx),
      IconButton(onPressed: g.deselect, icon: const Icon(Icons.close, size: 18)),
    ]);
  }

  Widget _buildBtn(DefenseKind k, int idx) {
    final spec = kDefenses[k]!;
    final why = g.whyNot(k, idx);
    return GestureDetector(
      onTap: why == null ? () => g.build(k, idx) : null,
      child: Opacity(
        opacity: why == null ? 1 : 0.45,
        child: Container(
          width: 108,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: Colors.white10, borderRadius: BorderRadius.circular(10)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            DefenseIcon(k, size: 46),
            Text(spec.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            why == null
                ? Text('${spec.levels[0].cost} 🪙',
                    style: const TextStyle(color: Color(0xFFFFD54F), fontSize: 12))
                : Text(why,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
            Text(spec.rule,
                style: const TextStyle(color: Colors.white54, fontSize: 9)),
          ]),
        ),
      ),
    );
  }

  Widget _towerPanel(Tower t) {
    final spec = kDefenses[t.kind]!;
    final lv = spec.levels[t.lvl];
    final up = g.upgradeCost(t);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      DefenseIcon(t.kind, lvl: t.lvl, size: 52),
      const SizedBox(width: 8),
      Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${spec.name} · سطح ${t.lvl + 1}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(
            'آسیب ${lv.damage.round()} · برد ${g.towerRange(t).round()}'
            '${lv.splash > 0 ? ' · انفجار ${lv.splash.round()}' : ''}'
            '${lv.slow > 0 ? ' · کندی ${(lv.slow * 100).round()}٪' : ''}',
            style: const TextStyle(fontSize: 11, color: Colors.white70)),
      ]),
      const SizedBox(width: 10),
      if (up != null)
        FilledButton(
          onPressed: g.gold >= up ? () => g.upgrade(t) : null,
          child: Text('ارتقا $up 🪙'),
        )
      else
        const Text('حداکثر سطح', style: TextStyle(color: Colors.amber)),
      const SizedBox(width: 6),
      OutlinedButton(
          onPressed: () => g.sell(t), child: Text('فروش +${g.sellValue(t)}')),
      IconButton(onPressed: g.deselect, icon: const Icon(Icons.close, size: 18)),
    ]);
  }
}


// =====================================================
//  صفحه‌ی لودینگ (بوت‌لودر)
// =====================================================
class LoadingView extends StatelessWidget {
  final WorldData world;
  final int level;
  final double progress;
  final String label;
  const LoadingView(
      {super.key,
      required this.world,
      required this.level,
      required this.progress,
      required this.label});

  @override
  Widget build(BuildContext context) {
    final th = world.theme;
    return Container(
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [th.bg, Colors.black])),
      child: Center(
        child: SizedBox(
          width: 340,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('دفاع از قلعه',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('${world.name} · مرحله $level',
                style: const TextStyle(fontSize: 15, color: Colors.white70)),
            const SizedBox(height: 22),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0).toDouble(),
                  minHeight: 12,
                  backgroundColor: Colors.white12,
                  color: th.tileA),
            ),
            const SizedBox(height: 10),
            Text('${(progress * 100).round()}٪ · $label',
                style: const TextStyle(fontSize: 13, color: Colors.white70)),
          ]),
        ),
      ),
    );
  }
}
