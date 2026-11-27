import 'package:flutter/material.dart';
import 'models.dart';
import 'theme.dart';

/// Train marker: a small rounded "4" badge with a chevron on the leading side (direction of travel).
/// observed = solid, stale = faded, timetable estimate = outlined ghost.
class TrainBadge extends StatelessWidget {
  final TrainRun run;
  const TrainBadge({super.key, required this.run});

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final kind = run.kind;
    final solid = kind != TrainKind.estimated;
    final opacity = switch (kind) { TrainKind.live => 1.0, TrainKind.lastSeen => 0.6, TrainKind.estimated => 0.75 };
    final fg = solid ? t.onAccent : t.accent;
    final chevron = Icon(run.direction == 0 ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, size: 18, color: fg);
    return Opacity(
      opacity: opacity,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: solid ? t.accent : t.surface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: solid ? t.surface : t.accent, width: solid ? 2 : 1.6),
          boxShadow: solid ? const [BoxShadow(blurRadius: 6, offset: Offset(0, 2), color: Color(0x33000000))] : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (run.direction == 1) chevron,
          Text('4', style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 13, height: 1)),
          if (run.direction == 0) chevron,
        ]),
      ),
    );
  }
}

/// Soft pulsing ring for incidents (driven by an AnimationController, not a timer).
class PulseRing extends StatelessWidget {
  final Animation<double> anim;
  final Color color;
  const PulseRing({super.key, required this.anim, required this.color});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: anim,
        builder: (_, __) {
          final v = anim.value;
          return Stack(alignment: Alignment.center, children: [
            Container(
              width: 18 + 30 * v, height: 18 + 30 * v,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.28 * (1 - v))),
            ),
            Container(
              width: 16, height: 16,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color, border: Border.all(color: Colors.white, width: 2)),
            ),
          ]);
        },
      );
}

/// Small status pill used on the map and in lists.
class Pill extends StatelessWidget {
  final String text; final Color color; final IconData? icon;
  const Pill({super.key, required this.text, required this.color, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 5)],
          Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12.5)),
        ]),
      );
}
