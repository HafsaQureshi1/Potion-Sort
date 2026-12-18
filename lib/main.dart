import 'dart:math';
import 'package:flutter/foundation.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'menu.dart';
import 'progress.dart';
import 'puzzle.dart';
import 'sound.dart';

/// Tests switch this off because they cannot download fonts.
bool kUseGoogleFonts = true;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Fonts ship inside the app (assets/google_fonts), so the game looks right offline and never
  // contacts Google's font servers. Their OFL licences show on the licence page.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final f in const ['OFL-archivo.txt', 'OFL-martianmono.txt']) {
      yield LicenseEntryWithLineBreaks(['google_fonts'], await rootBundle.loadString('assets/google_fonts/$f'));
    }
  });
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  Sfx.instance.init();
  runApp(const ElixirSortApp());
}

class ElixirSortApp extends StatelessWidget {
  const ElixirSortApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Potion Sort',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, scaffoldBackgroundColor: Palette.bgDeep),
      home: const SplashScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// Look & feel: a glowing night-blue to violet sky, bright clear liquids,
// glassware on wooden shelves and one warm yellow accent.
// ---------------------------------------------------------------------------

class Palette {
  static const bgTop = Color(0xFF081233);
  static const bgMid = Color(0xFF110B33);
  static const bgDeep = Color(0xFF1A0A2E);
  static const bg = bgMid;
  static const text = Color(0xFFFFFFFF);
  static const muted = Color(0xFFB9B4E0);
  static const glass = Color(0x22FFFFFF);
  static const glassBorder = Color(0x33FFFFFF);

  /// The accent (named "aqua" in the code from an earlier look): warm yellow.
  static const aqua = Color(0xFFFFD23F);
  static const aquaDeep = Color(0xFFFFA000);
  static const ink = Color(0xFF2A1A00); // text on the accent

  static const accent = LinearGradient(colors: [Color(0xFFFFE47A), aqua, aquaDeep], begin: Alignment.topCenter, end: Alignment.bottomCenter);

  /// Up to 19 clear, bright liquids. The first ten (used from level 1) are the
  /// classic sort colours; the rest are spread out so none looks alike.
  static const elixirs = [
    Color(0xFFFF1744), // red
    Color(0xFFFF8F00), // orange
    Color(0xFFFFEA00), // yellow
    Color(0xFF00E650), // green
    Color(0xFF2E6BFF), // blue
    Color(0xFFB026FF), // purple
    Color(0xFFFF2BD6), // pink
    Color(0xFF00E5FF), // cyan
    Color(0xFFB5652B), // brown
    Color(0xFFFFFFFF), // white
    Color(0xFF00A86B), // dark green
    Color(0xFFFFAB80), // peach
    Color(0xFFB8C4D6), // grey
    Color(0xFFD5004F), // crimson
    Color(0xFFC6FF00), // lime
    Color(0xFF1DE9B6), // mint
    Color(0xFF5C6BFF), // indigo
    Color(0xFFE6A8FF), // lilac
    Color(0xFFFFC400), // amber
  ];

  /// A liquid's (lit top, base) tones: clear colour with a little light on top.
  static (Color, Color) juiceOf(int i) {
    final base = elixirs[i % elixirs.length];
    // Kept close to the pure colour so every layer reads bright and clear.
    return (Color.lerp(base, Colors.white, 0.14)!, Color.lerp(base, Colors.black, 0.04)!);
  }
}

/// Body text and labels.
TextStyle font({double size = 14, FontWeight weight = FontWeight.w600, Color color = Palette.text, double? height, double? spacing}) {
  final base = TextStyle(fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: spacing);
  return kUseGoogleFonts ? GoogleFonts.archivo(textStyle: base) : base;
}

/// Bold display face for titles and big numbers.
TextStyle display({double size = 32, FontWeight weight = FontWeight.w800, Color color = Palette.text, double? spacing}) {
  final base = TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: spacing ?? -size * 0.02,
    height: 1.02,
    shadows: const [Shadow(color: Color(0x66000000), offset: Offset(0, 3), blurRadius: 8)],
  );
  return kUseGoogleFonts ? GoogleFonts.archivo(textStyle: base) : base;
}

/// Small labels and counters.
TextStyle mono({double size = 12, Color color = Palette.muted, double? spacing}) {
  final base = TextStyle(fontSize: size, fontWeight: FontWeight.w600, color: color, letterSpacing: spacing ?? 1.2);
  return kUseGoogleFonts ? GoogleFonts.martianMono(textStyle: base) : base;
}

/// Night-blue to violet sky with a soft glow at the top and twinkling specks.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.bgTop, Palette.bgMid, Palette.bgDeep],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.75),
                  radius: 0.9,
                  colors: [const Color(0xFF4FA3FF).withValues(alpha: 0.14), const Color(0xFF4FA3FF).withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          const Positioned.fill(child: CustomPaint(painter: _SparklePainter())),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(5);
    final dot = Paint();
    for (var i = 0; i < 32; i++) {
      final p = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
      final r = 0.5 + rng.nextDouble() * 1.1;
      dot.color = Colors.white.withValues(alpha: 0.1 + rng.nextDouble() * 0.3);
      canvas.drawCircle(p, r, dot);
      if (i % 16 == 0) {
        // A few four-point glints.
        final g = Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..strokeWidth = 1
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p - Offset(r * 3, 0), p + Offset(r * 3, 0), g);
        canvas.drawLine(p - Offset(0, r * 3), p + Offset(0, r * 3), g);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 16, this.padding});
  final Widget child;
  final double radius;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Palette.glass,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Palette.glassBorder),
      ),
      child: child,
    );
  }
}

class PrimaryButton extends StatefulWidget {
  const PrimaryButton({super.key, required this.label, required this.onTap, this.icon, this.big = false});
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool big;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: widget.big ? 46 : 22, vertical: widget.big ? 17 : 13),
          decoration: BoxDecoration(
            gradient: Palette.accent,
            borderRadius: BorderRadius.circular(40),
            boxShadow: [BoxShadow(color: Palette.aqua.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: Palette.ink, size: widget.big ? 26 : 20),
                const SizedBox(width: 8),
              ],
              Text(widget.label, style: font(size: widget.big ? 20 : 15, weight: FontWeight.w800, color: Palette.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, this.icon, this.glyph, required this.onTap, this.tooltip, this.badge});
  final IconData? icon;
  /// Custom drawing instead of [icon]; gets the colour to paint with.
  final Widget Function(Color color)? glyph;
  final VoidCallback? onTap;
  final String? tooltip;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Palette.glass, border: Border.all(color: Palette.glassBorder)),
                child: Builder(builder: (context) {
                  final c = onTap == null ? Palette.muted.withValues(alpha: 0.35) : Palette.text;
                  return glyph != null ? Center(child: glyph!(c)) : Icon(icon, color: c, size: 22);
                }),
              ),
              if (badge != null)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(gradient: Palette.accent, borderRadius: BorderRadius.circular(10)),
                    child: Text(badge!, style: font(size: 11, weight: FontWeight.w800, color: Palette.ink)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small bottle outline with a "+" beside it: "add one more bottle".
class AddBottlePainter extends CustomPainter {
  AddBottlePainter(this.color, {this.active = true});
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Bottle: neck + rounded body, on the left.
    final bx = w * 0.06, bw = w * 0.5, neckW = bw * 0.42;
    final nx = bx + (bw - neckW) / 2;
    final bottle = Path()
      ..moveTo(nx, h * 0.06)
      ..lineTo(nx + neckW, h * 0.06)
      ..lineTo(nx + neckW, h * 0.3)
      ..quadraticBezierTo(bx + bw, h * 0.34, bx + bw, h * 0.46)
      ..lineTo(bx + bw, h * 0.84)
      ..quadraticBezierTo(bx + bw, h * 0.96, bx + bw - 4, h * 0.96)
      ..lineTo(bx + 4, h * 0.96)
      ..quadraticBezierTo(bx, h * 0.96, bx, h * 0.84)
      ..lineTo(bx, h * 0.46)
      ..quadraticBezierTo(bx, h * 0.34, nx, h * 0.3)
      ..close();
    canvas.drawPath(bottle, line);
    // Plus at the right.
    final px = w * 0.8, py = h * 0.58, r = w * 0.15;
    final plus = Paint()
      ..color = active ? Palette.aqua : color
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(px - r, py), Offset(px + r, py), plus);
    canvas.drawLine(Offset(px, py - r), Offset(px, py + r), plus);
  }

  @override
  bool shouldRepaint(AddBottlePainter old) => old.color != color || old.active != active;
}

class SoundButton extends StatelessWidget {
  const SoundButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Sfx.instance.enabled,
      builder: (context, on, _) => GlassIconButton(
        icon: on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        tooltip: on ? 'Sound on' : 'Sound off',
        onTap: Sfx.instance.toggle,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Vial drawing
// ---------------------------------------------------------------------------

/// The kinds of glassware. Each level uses just one of them.
enum VialStyle { bottle, flask, beaker, tube, jar, cup }

/// The one shape every vial in [level] has; it changes from level to level.
VialStyle styleOf(int level) => VialStyle.values[(level - 1) % VialStyle.values.length];

/// Geometry of one piece of glassware in its own coordinates (origin top-left).
class VialShape {
  VialShape(double baseWidth, this.unit, this.cap, this.units, [this.style = VialStyle.tube])
      : width = baseWidth * _factor[style.index];
  static const _factor = [1.0, 1.06, 1.02, 0.86, 1.2, 1.12];

  final double width;
  final double unit; // height of one layer
  final int cap;
  final int units;
  final VialStyle style;

  bool get big => cap > units;

  /// Height of the empty part above the liquid: necks, rims and lids.
  double get neck => switch (style) {
        VialStyle.bottle => width * 0.62,
        VialStyle.flask => width * 0.7,
        VialStyle.beaker => width * 0.22,
        VialStyle.tube => width * 0.32,
        VialStyle.jar => width * 0.34,
        VialStyle.cup => width * 0.14,
      };

  double get _base => switch (style) {
        VialStyle.flask || VialStyle.tube => width * 0.04,
        _ => width * 0.03,
      };

  double get height => neck + cap * unit + _base;

  /// Inside of the glass where liquid sits.
  Rect get inner {
    // Thin glass: the liquid reaches right up to the walls.
    final inset = style == VialStyle.cup ? width * 0.07 : width * 0.04;
    return Rect.fromLTWH(inset, neck, width - inset * 2, cap * unit);
  }

  double get _bottomRadius => switch (style) {
        VialStyle.flask || VialStyle.tube => width * 0.46,
        VialStyle.bottle => width * 0.26,
        _ => width * 0.16,
      };

  Path outline() {
    final w = width, h = height;
    final r = _bottomRadius;
    switch (style) {
      case VialStyle.bottle:
      case VialStyle.flask:
        // Lip, narrow neck, rounded shoulders, body.
        final nw = w * (style == VialStyle.flask ? 0.38 : 0.46);
        final nx = (w - nw) / 2;
        final shoulder = neck * 0.62;
        return Path()
          ..moveTo(nx - w * 0.05, 0)
          ..lineTo(nx + nw + w * 0.05, 0)
          ..lineTo(nx + nw + w * 0.05, w * 0.1)
          ..lineTo(nx + nw, w * 0.12)
          ..lineTo(nx + nw, shoulder)
          ..quadraticBezierTo(w, shoulder, w, neck + w * 0.08)
          ..lineTo(w, h - r)
          ..arcToPoint(Offset(w - r, h), radius: Radius.circular(r))
          ..lineTo(r, h)
          ..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))
          ..lineTo(0, neck + w * 0.08)
          ..quadraticBezierTo(0, shoulder, nx, shoulder)
          ..lineTo(nx, w * 0.12)
          ..lineTo(nx - w * 0.05, w * 0.1)
          ..close();
      case VialStyle.beaker:
        // Straight walls, a flared rim and a pouring spout on the left.
        return Path()
          ..moveTo(-w * 0.06, 0)
          ..lineTo(w + w * 0.02, 0)
          ..lineTo(w, neck * 0.5)
          ..lineTo(w, h - r)
          ..arcToPoint(Offset(w - r, h), radius: Radius.circular(r))
          ..lineTo(r, h)
          ..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))
          ..lineTo(0, neck * 0.5)
          ..close();
      case VialStyle.tube:
        final rim = w * 0.06;
        return Path()
          ..moveTo(-rim, 0)
          ..lineTo(w + rim, 0)
          ..lineTo(w + rim, neck * 0.3)
          ..lineTo(w, neck * 0.45)
          ..lineTo(w, h - r)
          ..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))
          ..lineTo(0, neck * 0.45)
          ..lineTo(-rim, neck * 0.3)
          ..close();
      case VialStyle.jar:
        // Wide body with a short neck and a screw band.
        final nx = w * 0.12;
        return Path()
          ..moveTo(nx, 0)
          ..lineTo(w - nx, 0)
          ..lineTo(w - nx, neck * 0.55)
          ..quadraticBezierTo(w, neck * 0.6, w, neck)
          ..lineTo(w, h - r)
          ..arcToPoint(Offset(w - r, h), radius: Radius.circular(r))
          ..lineTo(r, h)
          ..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))
          ..lineTo(0, neck)
          ..quadraticBezierTo(0, neck * 0.6, nx, neck * 0.55)
          ..close();
      case VialStyle.cup:
        // Slightly tapered tumbler; its handle is drawn separately.
        final taper = w * 0.06;
        return Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w - taper, h - r)
          ..arcToPoint(Offset(w - taper - r, h), radius: Radius.circular(r))
          ..lineTo(taper + r, h)
          ..arcToPoint(Offset(taper, h - r), radius: Radius.circular(r))
          ..close();
    }
  }

  /// The cup's handle, outside its body.
  Path? handle() {
    if (style != VialStyle.cup) return null;
    final w = width, h = height;
    return Path()
      ..moveTo(w - w * 0.02, h * 0.22)
      ..cubicTo(w + w * 0.42, h * 0.2, w + w * 0.42, h * 0.7, w - w * 0.05, h * 0.68);
  }

  /// The liquid fills the glass's own shape (walls and rounded bottom).
  Path liquidClip() {
    final band = Path()..addRect(Rect.fromLTRB(-width, neck, width * 2, height + 2));
    return Path.combine(PathOperation.intersect, outline(), band);
  }

  /// Point where liquid leaves the vial when pouring.
  Offset get mouth => Offset(style == VialStyle.beaker ? -width * 0.04 : width / 2, 0);
}

/// Paints one vial. [layers] are bottom-first; [extra] adds a partial layer of
/// [extraColor] on top (liquid flowing in), and [drain] removes a partial
/// amount from the top (liquid flowing out). [reflection] mirrors the vial on
/// the black floor, like a product shot.
void paintVial(
  Canvas canvas,
  VialShape s, {
  required List<int> layers,
  double extra = 0,
  int extraColor = 0,
  double drain = 0,
  double time = 0,
  double seal = 0, // 0..1 cap animation, 0 = not sealed
  bool selected = false,
  double phase = 0,
  bool reflection = false,
}) {
  final outline = s.outline();
  final inner = s.inner;

  // Which layers show, and how tall each is (partial while pouring).
  final drawn = <(int, double)>[];
  final total = layers.length - drain;
  for (var i = 0; i < layers.length; i++) {
    final h = (total - i).clamp(0.0, 1.0);
    if (h <= 0) break;
    drawn.add((layers[i], h));
  }
  if (extra > 0) drawn.add((extraColor, extra));

  (Color, Color) juiceOf(int color) => Palette.juiceOf(color);

  // Liquid: each layer a two-tone juice (bright on top, deep below), then the
  // whole column shaded like liquid in round glass: lit on the left, dark at
  // the right edge, with a soft glossy streak.
  void paintLiquid(Canvas c, {double alpha = 1}) {
    // Neighbouring layers of the same colour pour as one body of liquid, so
    // they are painted as a single block with no bands between them.
    final runs = <(int, double)>[];
    for (final (color, h) in drawn) {
      if (runs.isNotEmpty && runs.last.$1 == color) {
        runs[runs.length - 1] = (color, runs.last.$2 + h);
      } else {
        runs.add((color, h));
      }
    }
    var y = inner.bottom;
    for (final (color, h) in runs) {
      final (light, deep) = juiceOf(color);
      final top = y - h * s.unit;
      // Painted wall to wall (the clip gives it the glass's shape); the bottom
      // layer also fills the glass's rounded base.
      final rect = Rect.fromLTRB(0, top, s.width, y == inner.bottom ? s.height + 2 : y + 0.6);
      c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [light.withValues(alpha: alpha), Color.lerp(light, deep, 0.55)!.withValues(alpha: alpha), deep.withValues(alpha: alpha)],
            stops: const [0, 0.45, 1],
          ).createShader(rect),
      );
      y = top;
    }
    if (drawn.isEmpty) return;
    final column = Rect.fromLTRB(0, y, s.width, s.height + 2);
    c.drawRect(
      column,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.18 * alpha),
            Colors.white.withValues(alpha: 0.0),
            Colors.black.withValues(alpha: 0.0),
            Colors.black.withValues(alpha: 0.10 * alpha),
          ],
          stops: const [0, 0.28, 0.6, 1],
        ).createShader(column),
    );
    final streak = Rect.fromLTRB(inner.left + inner.width * 0.14, y + s.unit * 0.25, inner.left + inner.width * 0.26, inner.bottom - s.unit * 0.3);
    if (streak.height > 0) {
      c.drawRRect(
        RRect.fromRectAndRadius(streak, Radius.circular(streak.width)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: 0.32 * alpha), Colors.white.withValues(alpha: 0.05 * alpha)],
          ).createShader(streak),
      );
    }
  }

  // Reflection on the floor, fading out quickly.
  if (reflection && drawn.isNotEmpty) {
    final floor = s.height;
    final depth = min(s.width * 0.5, inner.height);
    final area = Rect.fromLTWH(0, floor + 2, s.width, depth);
    canvas.saveLayer(area, Paint());
    canvas.save();
    canvas.translate(0, floor * 2 + 4);
    canvas.scale(1, -1);
    canvas.clipPath(s.liquidClip());
    paintLiquid(canvas, alpha: 0.5);
    canvas.restore();
    canvas.drawRect(
      area,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
        ).createShader(area),
    );
    canvas.restore();
  }

  // Glass body: barely-there fill, brighter at the edges.
  final body = outline.getBounds();
  canvas.drawPath(
    outline,
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x18FFFFFF), Color(0x05FFFFFF), Color(0x05FFFFFF), Color(0x14FFFFFF)],
        stops: [0, 0.3, 0.7, 1],
      ).createShader(body),
  );

  // Liquid and surface.
  canvas.save();
  canvas.clipPath(s.liquidClip());
  paintLiquid(canvas);
  var y = inner.bottom;
  for (var k = 0; k < drawn.length; k++) {
    final (color, h) = drawn[k];
    final top = y - h * s.unit;
    // A hairline only where two different colours meet; same colours merge.
    if (k > 0 && drawn[k - 1].$1 != color) {
      canvas.drawLine(Offset(inner.left, y), Offset(inner.right, y), Paint()..color = Colors.black.withValues(alpha: 0.22)..strokeWidth = 1);
    }
    y = top;
  }
  if (drawn.isNotEmpty) {
    final (light, deep) = juiceOf(drawn.last.$1);
    final liquidTop = y;

    // Bubbles drifting up through the liquid.
    final depth = inner.bottom - liquidTop;
    if (depth > s.unit * 0.6) {
      final bubble = Paint()..color = Colors.white.withValues(alpha: 0.38);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.55);
      for (var b = 0; b < 2; b++) {
        final seed = phase * 7.3 + b * 2.17;
        final speed = 0.12 + (seed * 13 % 1) * 0.1;
        final t = (time * speed + seed) % 1.0;
        final by = inner.bottom - s.unit * 0.2 - t * (depth - s.unit * 0.35);
        final bx = inner.left + inner.width * (0.3 + (seed * 3.1 % 0.5)) + sin(time * 2 + seed) * inner.width * 0.05;
        final r = s.unit * (0.045 + (seed * 5 % 1) * 0.04);
        canvas.drawCircle(Offset(bx, by), r, bubble);
        canvas.drawCircle(Offset(bx, by), r, ring);
      }
    }

    // The liquid's surface seen slightly from above: an oval that sways gently.
    final tilt = sin(time * 1.8 + phase) * s.unit * 0.04;
    final surface = Rect.fromCenter(center: Offset(s.width / 2, liquidTop + tilt), width: s.width, height: s.unit * 0.34);
    canvas.drawOval(
      surface,
      Paint()
        ..shader = LinearGradient(
          colors: [Color.lerp(light, Colors.white, 0.35)!, light, Color.lerp(light, deep, 0.4)!],
          stops: const [0, 0.45, 1],
        ).createShader(surface),
    );
    canvas.drawOval(
      surface,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.55),
    );
  }
  canvas.restore();

  // Glass edge, rim and highlights.
  canvas.drawPath(
    outline,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected ? 2 : 1.3
      ..color = selected ? Palette.aqua : Colors.white.withValues(alpha: 0.42),
  );
  final streak = Paint()
    ..strokeCap = StrokeCap.round
    ..color = Colors.white.withValues(alpha: 0.38)
    ..strokeWidth = s.width * 0.05;
  canvas.drawLine(Offset(s.width * 0.2, s.neck + 4), Offset(s.width * 0.2, s.neck + inner.height * 0.55), streak);
  canvas.drawLine(
    Offset(s.width * 0.8, s.neck + inner.height * 0.2),
    Offset(s.width * 0.8, s.neck + inner.height * 0.32),
    streak..color = Colors.white.withValues(alpha: 0.16),
  );
  // Cup handle.
  final handle = s.handle();
  if (handle != null) {
    canvas.drawPath(
      handle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * 0.09
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.45),
    );
  }
  // Jars wear a screw band at the neck.
  if (s.style == VialStyle.jar) {
    final band = Rect.fromLTWH(s.width * 0.1, s.neck * 0.06, s.width * 0.8, s.neck * 0.32);
    canvas.drawRRect(
      RRect.fromRectAndRadius(band, Radius.circular(s.width * 0.06)),
      Paint()..shader = Palette.accent.createShader(band),
    );
  }

  // Once a colour is complete, a small cap in that colour drops onto the
  // glass's mouth: sized to the opening, with a ribbed band and a shine.
  if (seal > 0 && layers.isNotEmpty) {
    final t = Curves.easeOutBack.transform(seal.clamp(0.0, 1.0));
    final w = s.width;
    final capW = w *
        switch (s.style) {
          VialStyle.bottle => 0.62,
          VialStyle.flask => 0.54,
          VialStyle.jar => 0.82,
          VialStyle.cup => 1.02,
          _ => 1.1, // beaker, tube: rim width
        };
    final capH = min(w * 0.3, capW * 0.42);
    final drop = (1 - t) * -w * 0.9;
    final cap = Rect.fromLTWH((w - capW) / 2, -capH * 0.62 + drop, capW, capH);
    final (light, deep) = Palette.juiceOf(layers.first);
    final opacity = seal.clamp(0.0, 1.0) < 0.15 ? seal / 0.15 : 1.0;
    // Soft shadow on the glass under the cap.
    canvas.drawRRect(
      RRect.fromRectAndRadius(cap.shift(Offset(0, capH * 0.18)), Radius.circular(capH * 0.35)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    // Body: rounded top, slightly flat bottom.
    final body = RRect.fromRectAndCorners(
      cap,
      topLeft: Radius.circular(capH * 0.45),
      topRight: Radius.circular(capH * 0.45),
      bottomLeft: Radius.circular(capH * 0.2),
      bottomRight: Radius.circular(capH * 0.2),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(light, Colors.white, 0.45)!.withValues(alpha: opacity),
            light.withValues(alpha: opacity),
            Color.lerp(deep, Colors.black, 0.25)!.withValues(alpha: opacity),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(cap),
    );
    // Ribs along the lower band.
    final rib = Paint()
      ..color = Colors.black.withValues(alpha: 0.16 * opacity)
      ..strokeWidth = 1;
    final ribs = (capW / 5).floor().clamp(4, 14);
    for (var k = 1; k < ribs; k++) {
      final x = cap.left + cap.width * k / ribs;
      canvas.drawLine(Offset(x, cap.top + capH * 0.5), Offset(x, cap.bottom - 1), rib);
    }
    // Shine along the top.
    final shine = Rect.fromLTWH(cap.left + capW * 0.16, cap.top + capH * 0.14, capW * 0.42, capH * 0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shine, Radius.circular(shine.height)),
      Paint()..color = Colors.white.withValues(alpha: 0.55 * opacity),
    );
    // Fine outline so the cap reads on light colours too.
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.35 * opacity),
    );
  }
}

// ---------------------------------------------------------------------------
// Game
// ---------------------------------------------------------------------------

class _Pour {
  _Pour(this.from, this.to, this.amount, this.color, this.start);
  final int from;
  final int to;
  final int amount;
  final int color;
  final double start;
  static const duration = 0.85;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.levelNumber});
  final int levelNumber;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  final Sfx _sfx = Sfx.instance;
  late final Ticker _ticker = createTicker(_onTick);
  final ValueNotifier<double> _time = ValueNotifier(0);

  late int _levelNumber = widget.levelNumber;
  Puzzle? _puzzle;
  List<int> _caps = [];
  List<List<int>> _vials = [];
  final List<(List<int>, List<List<int>>, int)> _history = []; // caps, vials, moves
  int _moves = 0;
  bool _flaskUsed = false;
  int? _selected;
  /// Pours still animating. Several can run at once, each between its own
  /// pair of vials; [_vials] holds the layers as they were before them.
  final List<_Pour> _pours = [];
  final Map<int, double> _sealedAt = {};
  int? _shakeVial;
  double _shakeAt = -10;
  bool _won = false;
  int _earned = 0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    _load(_levelNumber);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _load(int n) async {
    setState(() {
      _levelNumber = n;
      _puzzle = null;
    });
    final p = await Levels.get(n);
    final saved = await Progress.loadRun(n, p.signature);
    if (!mounted) return;
    setState(() {
      _puzzle = p;
      _caps = [...(saved?.caps ?? p.caps)];
      _vials = [for (final v in saved?.vials ?? p.vials) [...v]];
      _moves = saved?.moves ?? 0;
      _flaskUsed = saved?.flaskUsed ?? false;
      _history.clear();
      _selected = null;
      _pours.clear();
      _won = false;
      _sealedAt
        ..clear()
        ..addAll({
          for (var i = 0; i < _vials.length; i++)
            if (isSealed(_vials[i], _caps[i], p.units)) i: -10,
        });
    });
  }

  void _saveRun() {
    Progress.saveRun(SavedRun(
      level: _levelNumber,
      caps: _caps,
      vials: _vials,
      moves: _moves,
      flaskUsed: _flaskUsed,
      signature: _puzzle?.signature,
    ));
  }

  void _onTick(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    _time.value = now;
    for (final pour in [..._pours]) {
      if (now >= pour.start + _Pour.duration) _finishPour(pour);
    }
  }

  double get _now => _time.value;

  /// Vials as they will be once every running pour has landed.
  List<List<int>> get _settled {
    final v = [for (final x in _vials) [...x]];
    for (final pour in _pours) {
      pourLayers(v, pour.from, pour.to, pour.amount);
    }
    return v;
  }

  /// A vial that is pouring or being poured into can't be touched until it's done.
  bool _busy(int i) => _pours.any((q) => q.from == i || q.to == i);

  int get _sealedCount => _puzzle == null
      ? 0
      : [for (var i = 0; i < _vials.length; i++) isSealed(_vials[i], _caps[i], _puzzle!.units)].where((s) => s).length;

  // ---------- Moves ----------

  void _tapVial(int i) {
    final p = _puzzle;
    if (p == null || _won || _busy(i)) return;
    final vials = _settled;
    final sel = _selected;
    if (sel == null) {
      if (vials[i].isEmpty || isSealed(vials[i], _caps[i], p.units)) {
        _invalid(i);
        return;
      }
      _sfx.play('tap', volume: 0.6);
      setState(() => _selected = i);
      return;
    }
    if (sel == i) {
      setState(() => _selected = null);
      return;
    }
    final amount = pourAmount(vials, _caps, p.units, sel, i);
    if (amount == 0) {
      _invalid(i);
      setState(() => _selected = null);
      return;
    }
    _history.add(([..._caps], vials, _moves + _pours.length));
    // The stream starts once the vial has tipped over its target (about a
    // quarter of the way into the pour animation), so the sound waits for it.
    Future.delayed(Duration(milliseconds: (_Pour.duration * 0.26 * 1000).round()), () {
      if (mounted) _sfx.playPour(volume: 0.9);
    });
    _sfx.haptic(HapticKind.light);
    setState(() {
      _pours.add(_Pour(sel, i, amount, vials[sel].last, _now));
      _selected = null;
    });
  }

  void _finishPour(_Pour pour) {
    final p = _puzzle!;
    setState(() {
      pourLayers(_vials, pour.from, pour.to, pour.amount);
      _moves++;
      _pours.remove(pour);
      if (isSealed(_vials[pour.to], _caps[pour.to], p.units)) {
        _sealedAt[pour.to] = _now;
        _sfx.play('seal');
        _sfx.haptic(HapticKind.medium);
      }
      if (_pours.isEmpty && isSolved(_vials, _caps, p.units)) _win();
    });
    if (!_won) _saveRun();
  }

  void _invalid(int i) {
    _sfx.play('invalid', volume: 0.6);
    _sfx.haptic(HapticKind.light);
    setState(() {
      _shakeVial = i;
      _shakeAt = _now;
    });
  }

  void _undo() {
    if (_history.isEmpty || _pours.isNotEmpty || _won) return;
    final (caps, vials, moves) = _history.removeLast();
    _sfx.play('undo', volume: 0.7);
    setState(() {
      _caps = caps;
      _vials = vials;
      _moves = moves;
      _selected = null;
      _sealedAt.removeWhere((i, _) => i >= _vials.length || !isSealed(_vials[i], _caps[i], _puzzle!.units));
    });
    _saveRun();
  }

  /// One extra empty vial per level, at the cost of the third star.
  void _addFlask() {
    final p = _puzzle;
    if (p == null || _flaskUsed || _won) return;
    _sfx.play('flask');
    _sfx.haptic(HapticKind.medium);
    setState(() {
      _flaskUsed = true;
      _caps = [..._caps, p.units];
      _vials = [..._vials, <int>[]];
      _selected = null;
    });
    _saveRun();
  }

  void _restart() {
    _sfx.play('undo', volume: 0.7);
    Progress.clearRun();
    final p = _puzzle;
    if (p == null) return;
    setState(() {
      _caps = [...p.caps];
      _vials = [for (final v in p.vials) [...v]];
      _moves = 0;
      _flaskUsed = false;
      _history.clear();
      _selected = null;
      _sealedAt.clear();
      _won = false;
    });
  }

  void _win() {
    _won = true;
    final par = _puzzle!.par;
    var stars = _moves <= par ? 3 : (_moves <= par * 1.5 ? 2 : 1);
    if (_flaskUsed) stars = min(stars, 2);
    _earned = stars;
    Progress.complete(_levelNumber, stars);
    Progress.clearRun();
    Future.delayed(const Duration(milliseconds: 500), () {
      _sfx.play('win');
      _sfx.haptic(HapticKind.heavy);
    });
    for (var s = 0; s < stars; s++) {
      Future.delayed(Duration(milliseconds: 1250 + s * 220), () => _sfx.play('star', volume: 0.8));
    }
  }

  void _next() {
    _sfx.play('tap');
    _load(min(_levelNumber + 1, kLevelCount));
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final p = _puzzle;
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: p == null
              ? const Center(child: CircularProgressIndicator(color: Palette.aqua, strokeWidth: 2.5))
              : Stack(
                  children: [
                    Column(
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 26, 16, 0), // breathing room under the phone's status bar
                              child: Column(
                                children: [
                                  _topBar(),
                                  const SizedBox(height: 12),
                                  _statusRow(p),
                                  const SizedBox(height: 26),
                                  _title(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(child: _board(p)),
                        Padding(padding: const EdgeInsets.only(bottom: 14, top: 4), child: _bottomBar()),
                      ],
                    ),
                    if (_won) _winOverlay(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).maybePop()),
        const Spacer(),
        const SoundButton(),
      ],
    );
  }

  /// The level name, above the glassware.
  Widget _title() => Text('Level $_levelNumber', style: display(size: 24));

  Widget _chip(IconData icon, String text) {
    return Glass(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Palette.aqua, size: 17),
          const SizedBox(width: 7),
          Text(text, style: font(size: 14, weight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _statusRow(Puzzle p) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: _chip(Icons.water_drop_outlined, _moves == 1 ? '1 move' : '$_moves moves'))),
        const SizedBox(width: 10),
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: _chip(Icons.verified_outlined, '$_sealedCount / ${p.colors} sealed'))),
      ],
    );
  }

  Widget _bottomBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GlassIconButton(icon: Icons.refresh_rounded, tooltip: 'Restart level', onTap: _restart),
        const SizedBox(width: 18),
        GlassIconButton(icon: Icons.undo_rounded, tooltip: 'Undo', onTap: _history.isEmpty ? null : _undo),
        const SizedBox(width: 18),
        GlassIconButton(
          glyph: (c) => CustomPaint(size: const Size(26, 26), painter: AddBottlePainter(c, active: !_flaskUsed)),
          tooltip: 'Add an empty bottle (costs a star)',
          badge: _flaskUsed ? null : '1',
          onTap: _flaskUsed ? null : _addFlask,
        ),
      ],
    );
  }

  Widget _board(Puzzle p) {
    return LayoutBuilder(builder: (context, box) {
      final styles = List.filled(_caps.length, styleOf(_levelNumber)); // the extra bottle matches the rest
      final layout = BoardLayout.compute(Size(box.maxWidth, box.maxHeight), _caps, p.units, styles);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final i = layout.hit(d.localPosition);
          if (i != null) _tapVial(i);
        },
        child: CustomPaint(
          size: Size(box.maxWidth, box.maxHeight),
          painter: _BoardPainter(
            layout: layout,
            vials: _vials,
            units: p.units,
            time: _time,
            selected: _selected,
            pours: [..._pours],
            sealedAt: _sealedAt,
            shakeVial: _shakeVial,
            shakeAt: _shakeAt,
          ),
        ),
      );
    });
  }

  Widget _winOverlay() {
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10 * v, sigmaY: 10 * v),
          child: Container(
            color: Palette.bgDeep.withValues(alpha: 0.55 * v),
            child: Opacity(opacity: v, child: Transform.scale(scale: 0.92 + 0.08 * v, child: child)),
          ),
        ),
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(28),
            padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
            constraints: const BoxConstraints(maxWidth: 360),
            decoration: BoxDecoration(
              color: Palette.bgMid,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Palette.glassBorder),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 50)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _stars(),
                const SizedBox(height: 14),
                Text('Perfectly sorted', style: display(size: 34)),
                const SizedBox(height: 6),
                Text('Level $_levelNumber · $_moves moves', style: font(size: 15, color: Palette.muted)),
                const SizedBox(height: 24),
                if (_levelNumber < kLevelCount)
                  PrimaryButton(label: 'Next level', icon: Icons.arrow_forward_rounded, onTap: _next)
                else
                  PrimaryButton(label: 'Play again', icon: Icons.refresh_rounded, onTap: _restart),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text('All levels', style: font(size: 15, color: Palette.muted)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stars() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var s = 0; s < 3; s++)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 1250 + s * 220),
            builder: (context, v, _) {
              final total = 1250 + s * 220;
              final local = ((v * total - (total - 300)) / 300).clamp(0.0, 1.0);
              final on = s < _earned;
              return Padding(
                padding: EdgeInsets.only(left: 4, right: 4, bottom: s == 1 ? 14 : 0),
                child: Transform.scale(
                  scale: on ? Curves.easeOutBack.transform(local) : 1,
                  child: Icon(Icons.star_rounded, size: s == 1 ? 62 : 48, color: on ? Palette.aqua : Palette.muted.withValues(alpha: 0.25)),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Where each vial sits on screen. Tries every column count and keeps the one
/// that lets the vials be largest.
class BoardLayout {
  BoardLayout(this.rects, this.shapes);
  final List<Rect> rects;
  final List<VialShape> shapes;

  static BoardLayout compute(Size box, List<int> caps, int units, List<VialStyle> styles) {
    final n = caps.length;
    final maxCap = caps.reduce(max);
    // Size the glassware for every column count, then take the layout with the
    // fewest rows that keeps the pieces nearly as big as the biggest option:
    // fewer, fuller rows read calmer (10 vials sit as two rows of five).
    final options = <(int, double)>[]; // columns, vial width
    for (var cols = min(3, n); cols <= n; cols++) {
      final rows = (n / cols).ceil();
      // Kept modest so the glassware never crowds the screen.
      final w0 = min(58.0, box.width / cols * 0.5);
      final unit0 = w0 * 0.6;
      final rowH0 = maxCap * unit0 + w0 * 0.95 + 34;
      final k = min(1.0, box.height * 0.82 / (rows * rowH0)); // leave air around the board
      options.add((cols, w0 * k));
    }
    final biggest = options.map((o) => o.$2).reduce(max);
    var bestCols = options.first.$1;
    var bestW = 0.0;
    var bestRows = 1 << 30;
    for (final (cols, width) in options) {
      final rows = (n / cols).ceil();
      if (width < biggest * 0.85) continue;
      if (rows < bestRows || (rows == bestRows && width > bestW)) {
        bestRows = rows;
        bestCols = cols;
        bestW = width;
      }
    }
    final w = bestW, unit = w * 0.6;
    final rows = (n / bestCols).ceil();
    final rowH = maxCap * unit + w * 0.95 + 34;
    // Any spare height goes mostly below the glassware, so it sits close to the title.
    final top = max(0.0, (box.height - rows * rowH) * 0.08);
    final rects = <Rect>[];
    final shapes = <VialShape>[];
    for (var r = 0; r < rows; r++) {
      final inRow = min(bestCols, n - r * bestCols);
      final cellW = box.width / bestCols;
      final left = (box.width - inRow * cellW) / 2;
      for (var c = 0; c < inRow; c++) {
        final i = r * bestCols + c;
        final s = VialShape(w, unit, caps[i], units, styles[i]);
        // Cups are centred with their handle, so the handle never leaves the screen.
        final x = left + c * cellW + (cellW - s.width) / 2 - (s.style == VialStyle.cup ? s.width * 0.18 : 0);
        final bottom = top + (r + 1) * rowH - 18; // glassware stands on a shelf per row
        rects.add(Rect.fromLTWH(x, bottom - s.height, s.width, s.height));
        shapes.add(s);
      }
    }
    // Place the glassware itself (not its reserved rows) a little above the
    // middle of the free space: clear of the title, but not floating low.
    final contentTop = rects.map((r) => r.top).reduce(min);
    final contentBottom = rects.map((r) => r.bottom).reduce(max);
    final spare = box.height - (contentBottom - contentTop);
    final shift = max(16.0, spare * 0.4) - contentTop;
    for (var i = 0; i < rects.length; i++) {
      rects[i] = rects[i].shift(Offset(0, shift));
    }
    return BoardLayout(rects, shapes);
  }

  int? hit(Offset p) {
    for (var i = 0; i < rects.length; i++) {
      if (rects[i].inflate(10).contains(p)) return i;
    }
    return null;
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.layout,
    required this.vials,
    required this.units,
    required this.time,
    required this.selected,
    required this.pours,
    required this.sealedAt,
    required this.shakeVial,
    required this.shakeAt,
  }) : super(repaint: time);

  final BoardLayout layout;
  final List<List<int>> vials;
  final int units;
  final ValueNotifier<double> time;
  final int? selected;
  final List<_Pour> pours;
  final Map<int, double> sealedAt;
  final int? shakeVial;
  final double shakeAt;

  @override
  void paint(Canvas canvas, Size size) {
    final now = time.value;

    // No shelves: just a soft shadow under each piece so it sits on something.
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    for (final r in layout.rects) {
      canvas.drawOval(Rect.fromCenter(center: Offset(r.center.dx, r.bottom + 3), width: r.width * 1.05, height: r.width * 0.2), shadow);
    }

    double tOf(_Pour p) => ((now - p.start) / _Pour.duration).clamp(0.0, 1.0);
    // Liquid moves during the middle of the animation.
    double flowOf(_Pour p) => Curves.easeInOut.transform(((tOf(p) - 0.28) / 0.44).clamp(0.0, 1.0)) * p.amount;
    final pouringFrom = {for (final p in pours) p.from};
    final pouringInto = {for (final p in pours) p.to: p};

    for (var i = 0; i < vials.length; i++) {
      if (pouringFrom.contains(i)) continue; // drawn last, on top
      final into = pouringInto[i];
      final rect = layout.rects[i];
      var dx = 0.0;
      if (i == shakeVial && now - shakeAt < 0.35) {
        final t = now - shakeAt;
        dx = sin(t * 60) * 5 * (1 - t / 0.35);
      }
      final lift = i == selected ? -14.0 : 0.0;
      canvas.save();
      canvas.translate(rect.left + dx, rect.top + lift);
      paintVial(
        canvas,
        layout.shapes[i],
        layers: vials[i],
        extra: into != null ? flowOf(into) : 0,
        extraColor: into?.color ?? 0,
        time: now,
        phase: i * 1.3,
        seal: sealedAt.containsKey(i) ? ((now - sealedAt[i]!) / 0.6).clamp(0.0, 1.0) : 0,
        selected: i == selected,
      );
      canvas.restore();
    }

    for (final p in pours) {
      _paintPouring(canvas, p, tOf(p), flowOf(p), now);
    }
  }

  void _paintPouring(Canvas canvas, _Pour p, double t, double flow, double now) {
    final s = layout.shapes[p.from];
    final from = layout.rects[p.from];
    final to = layout.rects[p.to];
    final side = to.center.dx >= from.center.dx ? 1.0 : -1.0;

    // Mouth travels from above its own spot to just above the target's mouth.
    final restMouth = Offset(from.center.dx, from.top - 14);
    final pourMouth = Offset(to.center.dx - side * s.width * 0.12, to.top - s.unit * 0.9);
    final go = Curves.easeInOutCubic.transform((t / 0.28).clamp(0.0, 1.0));
    final back = Curves.easeInOutCubic.transform(((t - 0.72) / 0.28).clamp(0.0, 1.0));
    final k = go * (1 - back);
    final mouth = Offset.lerp(restMouth, pourMouth, k)!;
    final angle = side * 2.0 * k; // tipped well past horizontal while pouring

    // Stream of elixir.
    if (t > 0.26 && t < 0.74) {
      final (light, deep) = Palette.juiceOf(p.color);
      final base = Color.lerp(light, deep, 0.45)!;
      final targetShape = layout.shapes[p.to];
      final surfaceY = to.top + targetShape.inner.bottom - (vials[p.to].length + flow) * targetShape.unit;
      final streamW = s.unit * 0.22;
      final stream = Path()
        ..moveTo(mouth.dx - streamW / 2, mouth.dy)
        ..lineTo(mouth.dx + streamW / 2, mouth.dy);
      final wob = sin(now * 30) * streamW * 0.15;
      stream
        ..lineTo(mouth.dx + streamW * 0.35 + wob, surfaceY)
        ..lineTo(mouth.dx - streamW * 0.35 + wob, surfaceY)
        ..close();
      canvas.drawPath(stream, Paint()..color = base);
      canvas.drawCircle(Offset(mouth.dx + wob, surfaceY), streamW * 0.7, Paint()..color = Color.lerp(base, Colors.white, 0.4)!.withValues(alpha: 0.6));
    }

    canvas.save();
    canvas.translate(mouth.dx, mouth.dy);
    canvas.rotate(angle);
    canvas.translate(-s.mouth.dx, -s.mouth.dy);
    paintVial(canvas, s, layers: vials[p.from], drain: flow, time: now, selected: true, reflection: false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BoardPainter old) => true;
}
