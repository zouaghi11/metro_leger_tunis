import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data_service.dart';
import '../models.dart';
import 'tokens.dart';

/// Round line badge: the line number on its colour.
class LineBadge extends StatelessWidget {
  final LineInfo? line;
  final int fallbackId;
  final double size;
  const LineBadge({super.key, required this.line, required this.fallbackId, this.size = 34});
  @override
  Widget build(BuildContext context) {
    final c = line?.color ?? const Color(0xFF64748B);
    final code = line?.code ?? '$fallbackId';
    return Container(
      width: size, height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color.lerp(c, Colors.white, 0.22)!, c]),
        boxShadow: [BoxShadow(color: c.withAlpha(90), blurRadius: size / 3, offset: Offset(0, size / 10))],
      ),
      child: Text(code, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.48, height: 1)),
    );
  }
}

/// Train on the map.
///  live       -> solid colour, soft pulse
///  last seen  -> faded (position is a guess)
///  estimated  -> hollow ghost (timetable only)
/// incident ring: amber (maybe stopped) / red (stopped).
class TrainMarker extends StatelessWidget {
  final Color color;
  final TrainKind kind;
  final String incident;
  final bool lineUnsure;
  final Animation<double> pulse;
  const TrainMarker({super.key, required this.color, required this.kind, required this.incident,
      required this.lineUnsure, required this.pulse});

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final ring = incident == 'none' ? null : (incident == 'suspected' ? t.warn : t.danger);
    final solid = kind == TrainKind.live;
    final ghost = kind == TrainKind.estimated;
    final fill = ghost ? Colors.transparent : (solid ? color : color.withAlpha(130));
    return SizedBox(
      width: 56, height: 56,
      child: Stack(alignment: Alignment.center, children: [
        if (solid || ring != null)
          AnimatedBuilder(
            animation: pulse,
            builder: (_, __) {
              final v = Curves.easeOut.transform(pulse.value);
              final c = ring ?? color;
              return Container(
                width: 30 + 26 * v, height: 30 + 26 * v,
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.withAlpha(((1 - v) * 90).round())),
              );
            },
          ),
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle, color: fill,
            border: Border.all(color: ring ?? (ghost ? color : Colors.white), width: ring != null ? 3 : 2.2),
            boxShadow: ghost ? null : [BoxShadow(color: Colors.black.withAlpha(60), blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: Icon(Icons.tram_rounded, size: 18, color: ghost ? color : Colors.white),
        ),
        if (lineUnsure)
          Positioned(
            right: 6, top: 6,
            child: Container(
              width: 16, height: 16, alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: t.dark ? Colors.white : const Color(0xFF0E1A1D)),
              child: Text('?', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: t.dark ? Colors.black : Colors.white, height: 1)),
            ),
          ),
      ]),
    );
  }
}

class StationDot extends StatelessWidget {
  final Color color;
  final bool terminus;
  const StationDot({super.key, required this.color, this.terminus = false});
  @override
  Widget build(BuildContext context) {
    final s = terminus ? 18.0 : 14.0;
    return Container(
      width: s, height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle, color: Colors.white,
        border: Border.all(color: color, width: terminus ? 4.5 : 3.5),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 4, offset: const Offset(0, 1))],
      ),
    );
  }
}

/// The blue "you are here" dot.
class MeDot extends StatelessWidget {
  final Animation<double> pulse;
  const MeDot({super.key, required this.pulse});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44, height: 44,
      child: Stack(alignment: Alignment.center, children: [
        AnimatedBuilder(
          animation: pulse,
          builder: (_, __) => Container(
            width: 18 + 24 * pulse.value, height: 18 + 24 * pulse.value,
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2F7BFF).withAlpha(((1 - pulse.value) * 80).round())),
          ),
        ),
        Container(
          width: 18, height: 18,
          decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2F7BFF),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [BoxShadow(color: Colors.black.withAlpha(70), blurRadius: 6)]),
        ),
      ]),
    );
  }
}

/// Small helpers shared by sheets and lists
String etaText(AppState app, double? seconds) {
  if (seconds == null) return '';
  final m = (seconds / 60).ceil();
  if (m <= 0) return app.t('arriving');
  return app.t('in_min').replaceAll('{n}', '$m');
}

/// Name of the far end a train is heading to
String towardName(AppState app, DataService data, int lineId, int direction) {
  final st = data.stationsOf(lineId, servedOnly: true);
  if (st.isEmpty) return '';
  final s = direction == 0 ? st.last : st.first;
  return s.name(app.lang);
}

/// next served station in the train's direction
Station? nextStation(DataService data, TrainRun r) {
  final st = data.stationsOf(r.lineId, servedOnly: true);
  if (st.isEmpty) return null;
  final c = r.chainageNow(data.trackOf(r.lineId).length);
  if (r.direction == 0) {
    for (final s in st) { if (s.chainage >= c - 20) return s; }
    return null;
  } else {
    for (final s in st.reversed) { if (s.chainage <= c + 20) return s; }
    return null;
  }
}

double kmh(double mps) => math.max(0, mps) * 3.6;

/// A quiet section title
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 22, 6, 8),
      child: Text(text.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: t.inkFaint)),
    );
  }
}
