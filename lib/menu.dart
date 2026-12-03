import 'package:flutter/material.dart';

import 'main.dart';
import 'progress.dart';
import 'sound.dart';

Route<T> fadeRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 450),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, anim, _, child) {
      final a = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: child),
      );
    },
  );
}

const kTagline = 'Pour. Sort. Seal.';

// ---------------------------------------------------------------------------
// Logo: three vials of different sizes, the middle one corked and sealed
// ---------------------------------------------------------------------------

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 140, this.fill = 1});
  final double size;

  /// 0..1: how full the vials are (used to pour them in on the splash).
  final double fill;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _LogoPainter(fill)));
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.fill);
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.24;
    final unit = w * 0.62;
    final vials = [
      (VialShape(w, unit, 3, 4), [8, 9, 8], 0.0),
      (VialShape(w * 1.12, unit * 1.12, 4, 4), [1, 1, 1, 1], 1.0),
      (VialShape(w, unit, 5, 4), [5, 6, 5, 6], 0.0),
    ];
    final gap = size.width * 0.06;
    final totalW = vials.fold(0.0, (a, v) => a + v.$1.width) + gap * 2;
    var x = (size.width - totalW) / 2;
    final floor = size.height * 0.8; // leaves room for the reflection
    for (final (s, layers, seal) in vials) {
      final shown = (layers.length * fill).ceil();
      canvas.save();
      canvas.translate(x, floor - s.height);
      paintVial(
        canvas,
        s,
        layers: layers.take(shown).toList(),
        drain: shown - layers.length * fill,
        seal: seal > 0 ? ((fill - 0.7) / 0.3).clamp(0.0, 1.0) : 0,
      );
      canvas.restore();
      x += s.width + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.fill != fill;
}

class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.size = 46});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => Palette.accent.createShader(r),
      child: Text('Potion Sort', style: display(size: size, color: Colors.white, spacing: 0.5)),
    );
  }
}

// ---------------------------------------------------------------------------
// Splash
// ---------------------------------------------------------------------------

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    Levels.all(); // start loading levels while the splash plays
    _c.forward().then((_) {
      if (mounted) Navigator.of(context).pushReplacement(fadeRoute(const MenuScreen()));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final fill = Curves.easeInOut.transform(((t - 0.05) / 0.5).clamp(0.0, 1.0));
            final title = Curves.easeOut.transform(((t - 0.35) / 0.2).clamp(0.0, 1.0));
            final line = Curves.easeOut.transform(((t - 0.5) / 0.2).clamp(0.0, 1.0));
            final bar = ((t - 0.3) / 0.65).clamp(0.0, 1.0);
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Logo(size: 160, fill: fill),
                  const SizedBox(height: 22),
                  Opacity(opacity: title, child: Transform.translate(offset: Offset(0, 14 * (1 - title)), child: const BrandTitle())),
                  const SizedBox(height: 6),
                  Opacity(opacity: line, child: Text(kTagline, style: font(size: 15, color: Palette.muted))),
                  const SizedBox(height: 34),
                  Opacity(
                    opacity: line,
                    child: Container(
                      width: 170,
                      height: 4,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(color: Palette.glass, borderRadius: BorderRadius.circular(4)),
                      child: FractionallySizedBox(
                        widthFactor: bar,
                        child: Container(decoration: BoxDecoration(gradient: Palette.accent, borderRadius: BorderRadius.circular(4))),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Opacity(
                    opacity: line * 0.8,
                    child: Text('Loading ${(bar * 100).round()}%', style: font(size: 12, color: Palette.muted, spacing: 1)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Menu
// ---------------------------------------------------------------------------

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int _unlocked = 1;
  int _stars = 0;

  /// Level left unfinished last time, if any: Play continues it.
  int? _resume;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await Progress.unlocked();
    final s = await Progress.stars();
    final run = await Progress.savedRun();
    if (mounted) {
      setState(() {
        _unlocked = u;
        _resume = run?.level;
        _stars = s.values.fold(0, (a, b) => a + b);
      });
    }
  }

  Future<void> _open(Widget page) async {
    Sfx.instance.play('tap', volume: 0.7);
    await Navigator.of(context).push(fadeRoute(page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Stack(
            children: [
              // How to Play lives in a small icon so the menu keeps just two buttons.
              Positioned(
                top: 12,
                left: 16,
                child: GlassIconButton(icon: Icons.question_mark_rounded, tooltip: 'How to play', onTap: () => showHowToPlay(context)),
              ),
              const Positioned(top: 12, right: 16, child: SoundButton()),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Logo(size: 140),
                      const SizedBox(height: 14),
                      const BrandTitle(),
                      const SizedBox(height: 4),
                      Text(kTagline, style: font(size: 15, color: Palette.muted)),
                      const SizedBox(height: 24),
                      // The level and stars pill doubles as the way into the level map,
                      // so the menu keeps a single big button.
                      Tooltip(
                        message: 'All levels',
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () => _open(const LevelsScreen()),
                            child: Glass(
                              radius: 22,
                              padding: const EdgeInsets.fromLTRB(20, 12, 14, 12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('LEVEL', style: font(size: 12, color: Palette.muted, spacing: 2)),
                                  const SizedBox(width: 8),
                                  Text('$_unlocked', style: display(size: 26)),
                                  Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 16), color: Palette.glassBorder),
                                  const Icon(Icons.star_rounded, color: Palette.aqua, size: 22),
                                  const SizedBox(width: 6),
                                  Text('$_stars', style: display(size: 26)),
                                  const SizedBox(width: 12),
                                  const Icon(Icons.grid_view_rounded, color: Palette.muted, size: 18),
                                  const Icon(Icons.chevron_right_rounded, color: Palette.muted, size: 22),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      PrimaryButton(
                        label: _resume != null ? 'Continue' : 'Play',
                        icon: Icons.play_arrow_rounded,
                        big: true,
                        onTap: () => _open(GameScreen(levelNumber: _resume ?? _unlocked)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MenuButton extends StatelessWidget {
  const MenuButton({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Glass(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            child: Row(
              children: [
                Icon(icon, color: Palette.aqua, size: 22),
                const SizedBox(width: 14),
                Expanded(child: Text(label, style: font(size: 16, weight: FontWeight.w700))),
                const Icon(Icons.chevron_right_rounded, color: Palette.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showHowToPlay(BuildContext context) {
  Sfx.instance.play('tap', volume: 0.7);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      decoration: BoxDecoration(color: Palette.bgMid, borderRadius: BorderRadius.circular(26), border: Border.all(color: Palette.glassBorder)),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How to Play', style: display(size: 32)),
            const SizedBox(height: 16),
            _step(Icons.touch_app_outlined, 'Tap a bottle, then tap another to pour. Liquid only pours onto the same colour or into an empty bottle.'),
            _step(Icons.bolt_rounded, 'No waiting: while one pour is running you can start another between two other bottles.'),
            _step(Icons.verified_outlined, 'A bottle full of one colour gets a cap. Cap every colour to finish the level.'),
            _step(Icons.add_circle_outline_rounded, 'Stuck? Undo freely, or add one empty bottle with the + bottle button (it costs a star).'),
            const SizedBox(height: 8),
            Center(child: PrimaryButton(label: 'Got it', onTap: () => Navigator.pop(context))),
            const SizedBox(height: 14),
            // Credit required by the pour sound's CC BY 4.0 licence.
            Center(
              child: Text(
                'Pour sound: \u201CWater Glass Pour\u201D by BudgetPixel AI, CC BY 4.0',
                textAlign: TextAlign.center,
                style: font(size: 11, weight: FontWeight.w400, color: Palette.muted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _step(IconData icon, String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(gradient: Palette.accent, borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, color: Palette.ink, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 7), child: Text(text, style: font(size: 15, weight: FontWeight.w500, height: 1.4)))),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Level map
// ---------------------------------------------------------------------------

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  int _unlocked = 1;
  Map<int, int> _stars = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await Progress.unlocked();
    final s = await Progress.stars();
    if (mounted) {
      setState(() {
        _unlocked = u;
        _stars = s;
      });
    }
  }

  Future<void> _play(int n) async {
    Sfx.instance.play('tap', volume: 0.7);
    await Navigator.of(context).push(fadeRoute(GameScreen(levelNumber: n)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).maybePop()),
                        Expanded(child: Center(child: Text('Levels', style: display(size: 34)))),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.82,
                        ),
                        itemCount: kLevelCount,
                        itemBuilder: (context, i) => _tile(i + 1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(int n) {
    final locked = n > _unlocked;
    final current = n == _unlocked;
    final stars = _stars[n] ?? 0;
    return GestureDetector(
      onTap: locked ? null : () => _play(n),
      child: Column(
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: current ? Palette.accent : null,
                  color: current ? null : (locked ? const Color(0x08FFFFFF) : Palette.glass),
                  border: Border.all(color: current ? Colors.transparent : Palette.glassBorder),
                  boxShadow: current ? [BoxShadow(color: Palette.aquaDeep.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 6))] : null,
                ),
                alignment: Alignment.center,
                child: locked
                    ? Icon(Icons.lock_rounded, color: Palette.muted.withValues(alpha: 0.5), size: 22)
                    : Text('$n', style: display(size: 28, color: current ? Palette.ink : Palette.text)),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var s = 0; s < 3; s++)
                Icon(Icons.star_rounded, size: 14, color: s < stars ? Palette.aqua : Palette.muted.withValues(alpha: locked ? 0.12 : 0.3)),
            ],
          ),
        ],
      ),
    );
  }
}
