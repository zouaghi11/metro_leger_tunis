import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import 'tokens.dart';

/// "Liquid glass": a blurred, tinted, softly lit surface.
///  * real backdrop blur (what is behind the panel is visible but soft),
///  * two-stop fill that is brighter at the top-left (light comes from above),
///  * a thin gradient rim (bright where light hits, faint opposite) + a soft top highlight,
///  * a shadow that is drawn OUTSIDE the shape only (so the glass stays clear).
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;
  final bool blurEnabled;
  final Color? tint; // extra colour wash (e.g. line colour for a selected chip)
  final bool shadow;
  const Glass(
      {super.key,
      required this.child,
      this.radius = Tok.rCard,
      this.padding = EdgeInsets.zero,
      this.blur = 18,
      this.blurEnabled = true,
      this.tint,
      this.shadow = true});

  Widget _maybeBlur(bool off, Widget w) => off || !blurEnabled
      ? w
      : BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: w);

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final r = BorderRadius.circular(radius);
    final reduceEffects =
        context.select<AppState, bool>((a) => a.reduceEffects);
    return RepaintBoundary(
      child: CustomPaint(
        painter: shadow ? _ShadowPainter(r, t.glassShadow) : null,
        child: ClipRRect(
          borderRadius: r,
          child: _maybeBlur(
            reduceEffects,
            CustomPaint(
              foregroundPainter: _RimPainter(r, t),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tint == null
                          ? t.glassFillA
                          : Color.alphaBlend(
                              tint!.withAlpha(t.dark ? 70 : 60), t.glassFillA),
                      tint == null
                          ? t.glassFillB
                          : Color.alphaBlend(
                              tint!.withAlpha(t.dark ? 36 : 30), t.glassFillB),
                    ],
                  ),
                ),
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    if (!reduceEffects)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: t.dark ? 0.04 : 0.025,
                            child: Image.asset(
                              'assets/textures/glass_noise.png',
                              fit: BoxFit.cover,
                              repeat: ImageRepeat.repeat,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    Padding(padding: padding, child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShadowPainter extends CustomPainter {
  final BorderRadius r;
  final Color color;
  _ShadowPainter(this.r, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = r.toRRect(Offset.zero & size);
    canvas.save();
    // clip OUT the shape so the shadow never shows through the glass
    canvas.clipPath(Path.combine(
        PathOperation.difference,
        Path()..addRect((Offset.zero & size).inflate(80)),
        Path()..addRRect(rrect)));
    canvas.drawShadow(
        Path()..addRRect(rrect.shift(const Offset(0, 6))), color, 18, true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShadowPainter old) =>
      old.color != color || old.r != r;
}

class _RimPainter extends CustomPainter {
  final BorderRadius r;
  final Tok t;
  _RimPainter(this.r, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = r.toRRect(rect).deflate(0.6);
    // rim light
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          t.glassEdgeHi,
          t.glassEdgeLo,
          t.glassEdgeLo,
          t.glassEdgeHi.withAlpha(90)
        ],
        stops: const [0, 0.35, 0.7, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, rim);
    // soft specular band along the top
    final hi = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withAlpha(t.dark ? 34 : 90),
          Colors.white.withAlpha(0)
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.45));
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.45), hi);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RimPainter old) =>
      old.t.dark != t.dark || old.r != r;
}

/// Anything tappable on glass: springy press (scale), light haptic, 48 px minimum target.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;
  const Pressable(
      {super.key, required this.child, this.onTap, this.haptic = true});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Round glass icon button (map controls, header actions).
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String label;
  final double size;
  final Color? iconColor;
  final bool blurEnabled;
  const GlassIconButton(
      {super.key,
      required this.icon,
      required this.onTap,
      required this.label,
      this.size = 52,
      this.iconColor,
      this.blurEnabled = true});
  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Glass(
              radius: size / 2,
              blurEnabled: blurEnabled,
              child: Center(
                  child: Icon(icon, size: 24, color: iconColor ?? t.ink))),
        ),
      ),
    );
  }
}

/// Small pill (chips, status). [tint] colours the glass.
class GlassPill extends StatelessWidget {
  final Widget child;
  final Color? tint;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool blurEnabled;
  const GlassPill(
      {super.key,
      required this.child,
      this.tint,
      this.onTap,
      this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      this.blurEnabled = true});
  @override
  Widget build(BuildContext context) {
    final pill = Glass(
        radius: Tok.rPill,
        blurEnabled: blurEnabled,
        tint: tint,
        padding: padding,
        child: child);
    return onTap == null ? pill : Pressable(onTap: onTap, child: pill);
  }
}

/// Bottom sheet that is itself glass. Content scrolls; a grabber sits on top.
Future<T?> showGlassSheet<T>(BuildContext context,
    {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withAlpha(60),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
        child: Glass(
          radius: 32,
          blur: 34,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 10),
            Container(
                width: 38,
                height: 5,
                decoration: BoxDecoration(
                    color: Tok.of(ctx).inkFaint,
                    borderRadius: BorderRadius.circular(3))),
            Flexible(child: builder(ctx)),
          ]),
        ),
      ),
    ),
  );
}

/// Floating bottom navigation: one glass pill, a "liquid" highlight that slides between items.
class GlassNavBar extends StatelessWidget {
  final int index;
  final List<(IconData, IconData, String)> items; // icon, selected icon, label
  final ValueChanged<int> onChanged;
  const GlassNavBar(
      {super.key,
      required this.index,
      required this.items,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final n = items.length;
    return SizedBox(
      height: 68,
      child: Glass(
        radius: 34,
        padding: const EdgeInsets.all(6),
        child: Stack(children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            alignment:
                AlignmentDirectional(n == 1 ? 0 : -1 + 2 * index / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  color: t.dark
                      ? const Color(0x33FFFFFF)
                      : const Color(0xCCFFFFFF),
                  border: Border.all(
                      color: t.dark
                          ? const Color(0x40FFFFFF)
                          : const Color(0x66FFFFFF),
                      width: 0.8),
                  boxShadow: [
                    BoxShadow(
                        color: t.accent.withAlpha(t.dark ? 40 : 36),
                        blurRadius: 16)
                  ],
                ),
              ),
            ),
          ),
          Row(children: [
            for (var i = 0; i < n; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  label: items[i].$3,
                  child: Pressable(
                    onTap: () => onChanged(i),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Icon(i == index ? items[i].$2 : items[i].$1,
                                key: ValueKey(i == index),
                                size: 24,
                                color: i == index ? t.accent : t.inkSoft),
                          ),
                          const SizedBox(height: 2),
                          Text(items[i].$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: i == index ? t.accent : t.inkSoft)),
                        ]),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

/// Soft animated backdrop for screens that have no map (onboarding, settings): two colour blooms on a dark/light base.
class AuroraBackground extends StatelessWidget {
  final Widget child;
  final Color? accentA;
  final Color? accentB;
  const AuroraBackground(
      {super.key, required this.child, this.accentA, this.accentB});
  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final a = accentA ?? t.accent, b = accentB ?? const Color(0xFF3B82F6);
    return Stack(fit: StackFit.expand, children: [
      DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.bgTop, t.bg]))),
      Positioned.fill(
        child: IgnorePointer(
          child: Opacity(
            opacity: t.dark ? 0.35 : 0.15,
            child: const Image(
              image: AssetImage('assets/textures/onboarding_bg.png'),
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
      Positioned(
          top: -120,
          left: -80,
          child: _Bloom(color: a.withAlpha(t.dark ? 90 : 70), size: 340)),
      Positioned(
          bottom: -140,
          right: -100,
          child: _Bloom(color: b.withAlpha(t.dark ? 80 : 55), size: 380)),
      child,
    ]);
  }
}

class _Bloom extends StatelessWidget {
  final Color color;
  final double size;
  const _Bloom({required this.color, required this.size});
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [color, color.withAlpha(0)])),
        ),
      );
}
