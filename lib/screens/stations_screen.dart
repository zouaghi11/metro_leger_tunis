import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../data_service.dart';
import '../models.dart';
import '../ui/glass.dart';
import '../ui/sheets.dart';
import '../ui/tokens.dart';
import '../ui/widgets.dart';

/// Stations of ONE line (the one chosen on the map or here), as a vertical timeline with live arrival times.
class StationsScreen extends StatelessWidget {
  const StationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final t = Tok.of(context);
    final lineId = app.selectedLine ?? (data.lines.isEmpty ? 4 : data.lines.first.id);
    final line = data.line(lineId);
    final color = line?.color ?? t.accent;
    final stations = data.stationsOf(lineId, servedOnly: true);
    final live = data.runs.where((r) => r.kind == TrainKind.live && data.runOnLine(r, lineId)).toList();
    final topPad = MediaQuery.of(context).padding.top;

    String? nextFor(Station s, int dir) {
      final times = <double>[];
      for (final r in live.where((r) => r.direction == dir)) {
        final e = data.etaSeconds(r, s);
        if (e != null) times.add(e);
      }
      if (times.isEmpty) return null;
      times.sort();
      return etaText(app, times.first);
    }

    return AuroraBackground(
      accentA: color,
      child: RefreshIndicator.adaptive(
        onRefresh: () => data.refresh(),
        edgeOffset: topPad + 80,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: topPad + 14)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(app.t('tab_stations'), style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: t.ink)),
              ),
            ),
            // line chips
            SliverToBoxAdapter(
              child: SizedBox(
                height: 74,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  children: [
                    for (final l in data.lines) Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: GlassPill(
                        tint: l.id == lineId ? l.color : null,
                        padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                        onTap: () => app.selectLine(l.id),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          LineBadge(line: l, fallbackId: l.id, size: 28),
                          const SizedBox(width: 8),
                          Text(app.t('line_n').replaceAll('{n}', l.code),
                              style: TextStyle(fontWeight: FontWeight.w800, color: t.ink)),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (stations.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/textures/empty_state.png',
                        width: 180,
                        height: 180,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 16),
                      data.online
                          ? const CircularProgressIndicator.adaptive()
                          : Text(app.t('offline_banner'), style: TextStyle(color: t.inkSoft)),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 68 + 12 + MediaQuery.of(context).padding.bottom + 24),
                sliver: SliverToBoxAdapter(
                  child: Glass(
                    radius: 30, padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(children: [
                      for (var i = 0; i < stations.length; i++)
                        _StationRow(
                          s: stations[i], first: i == 0, last: i == stations.length - 1, color: color,
                          toward0: nextFor(stations[i], 0), toward1: nextFor(stations[i], 1),
                          onTap: () => showStationSheet(context, stations[i]),
                        ),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StationRow extends StatelessWidget {
  final Station s;
  final bool first, last;
  final Color color;
  final String? toward0, toward1;
  final VoidCallback onTap;
  const _StationRow({required this.s, required this.first, required this.last, required this.color,
      required this.toward0, required this.toward1, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = Tok.of(context);
    return Semantics(
      button: true, label: s.name(app.lang),
      child: Pressable(
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: Row(children: [
            // timeline rail
            SizedBox(
              width: 56,
              child: CustomPaint(
                painter: _RailPainter(color: color, first: first, last: last, terminus: s.terminus),
              ),
            ),
            Expanded(
              child: Text(s.name(app.lang), maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16.5, fontWeight: s.terminus ? FontWeight.w800 : FontWeight.w600, color: t.ink, height: 1.2)),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (toward0 != null) _eta(Icons.arrow_forward_rounded, toward0!, t),
                if (toward1 != null) _eta(Icons.arrow_back_rounded, toward1!, t),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _eta(IconData i, String text, Tok t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: t.ink)),
      ]);
}

class _RailPainter extends CustomPainter {
  final Color color;
  final bool first, last, terminus;
  _RailPainter({required this.color, required this.first, required this.last, required this.terminus});
  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final line = Paint()..color = color..strokeWidth = 5..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, first ? size.height / 2 : 0), Offset(x, last ? size.height / 2 : size.height), line);
    final r = terminus ? 8.5 : 6.5;
    canvas.drawCircle(Offset(x, size.height / 2), r, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(x, size.height / 2), r, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 3.5);
  }
  @override
  bool shouldRepaint(covariant _RailPainter old) => old.color != color || old.first != first || old.last != last;
}
