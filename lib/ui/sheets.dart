import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../data_service.dart';
import '../models.dart';
import 'glass.dart';
import 'tokens.dart';
import 'widgets.dart';

// ---------------------------------------------------------------------------------------------- line picker
/// Cards for every line. Used full-screen on first launch and inside a sheet afterwards.
class LinePickerList extends StatelessWidget {
  final void Function(int lineId) onPick;
  const LinePickerList({super.key, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final t = Tok.of(context);
    if (data.lines.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(40),
        child: Center(child: data.online
            ? const CircularProgressIndicator.adaptive()
            : Text(app.t('offline_banner'), textAlign: TextAlign.center, style: TextStyle(color: t.inkSoft))),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (final l in data.lines) ...[
        _LineCard(line: l, selected: app.selectedLine == l.id, onTap: () => onPick(l.id)),
        const SizedBox(height: 12),
      ],
    ]);
  }
}

class _LineCard extends StatelessWidget {
  final LineInfo line;
  final bool selected;
  final VoidCallback onTap;
  const _LineCard({required this.line, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final t = Tok.of(context);
    final st = data.stationsOf(line.id, servedOnly: true);
    final from = st.isEmpty ? '' : st.first.name(app.lang);
    final to = st.isEmpty ? '' : st.last.name(app.lang);
    final live = data.runs.where((r) => r.kind == TrainKind.live && data.runOnLine(r, line.id)).length;
    return Semantics(
      button: true, selected: selected,
      label: '${app.t('line_n').replaceAll('{n}', line.code)}, $from - $to',
      child: Pressable(
        onTap: onTap,
        child: Glass(
          radius: 28, tint: selected ? line.color : null,
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            LineBadge(line: line, fallbackId: line.id, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.t('line_n').replaceAll('{n}', line.code),
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: t.ink)),
                const SizedBox(height: 2),
                Text('$from  ↔  $to', maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, height: 1.25, color: t.inkSoft)),
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (live > 0)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: t.ok, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text('$live', style: TextStyle(fontWeight: FontWeight.w800, color: t.ink)),
                ])
              else
                Text('–', style: TextStyle(color: t.inkFaint)),
              const SizedBox(height: 4),
              Icon(selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                  color: selected ? line.color : t.inkFaint),
            ]),
          ]),
        ),
      ),
    );
  }
}

Future<void> showLineSheet(BuildContext context) {
  return showGlassSheet(context, builder: (ctx) {
    final app = ctx.read<AppState>();
    final t = Tok.of(ctx);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(app.t('choose_line'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: t.ink)),
        const SizedBox(height: 4),
        Text(app.t('choose_line_sub'), style: TextStyle(color: t.inkSoft, height: 1.35)),
        const SizedBox(height: 16),
        LinePickerList(onPick: (id) { app.selectLine(id); Navigator.of(ctx).pop(); }),
      ]),
    );
  });
}

// ---------------------------------------------------------------------------------------------- station sheet
Future<void> showStationSheet(BuildContext context, Station s) {
  return showGlassSheet(context, builder: (ctx) {
    return Consumer2<AppState, DataService>(builder: (ctx, app, data, _) {
      final t = Tok.of(ctx);
      final line = data.line(s.lineId);
      final live = data.runs.where((r) => r.kind == TrainKind.live && data.runOnLine(r, s.lineId)).toList();
      Widget dirRow(int dir) {
        final times = <double>[];
        for (final r in live.where((r) => r.direction == dir)) {
          final e = data.etaSeconds(r, s);
          if (e != null) times.add(e);
        }
        times.sort();
        final next = times.isEmpty ? null : times.first;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Icon(dir == 0 ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded, color: line?.color ?? t.accent),
            const SizedBox(width: 12),
            Expanded(child: Text(app.t('toward').replaceAll('{s}', towardName(app, data, s.lineId, dir)),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: t.ink))),
            if (next != null)
              Text(etaText(app, next), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: t.ink))
            else
              Text(app.t('no_live_short'), style: TextStyle(color: t.inkFaint)),
          ]),
        );
      }
      final st = data.stationsOf(s.lineId, servedOnly: true);
      final lastNo = st.isEmpty ? -1 : st.last.no;
      final firstNo = st.isEmpty ? -1 : st.first.no;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            LineBadge(line: line, fallbackId: s.lineId, size: 38),
            const SizedBox(width: 12),
            Expanded(child: Text(s.name(app.lang), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: t.ink, height: 1.1))),
          ]),
          const SizedBox(height: 14),
          Text(app.t('next_metros'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: t.inkFaint)),
          if (s.no != lastNo) dirRow(0),
          if (s.no != lastNo && s.no != firstNo) Divider(color: t.hair),
          if (s.no != firstNo) dirRow(1),
          const SizedBox(height: 4),
          Text(app.t('live_only_note'), style: TextStyle(fontSize: 12.5, color: t.inkFaint, height: 1.35)),
        ]),
      );
    });
  });
}

// ---------------------------------------------------------------------------------------------- train sheet
Future<void> showTrainSheet(BuildContext context, String runId) {
  return showGlassSheet(context, builder: (ctx) {
    return Consumer2<AppState, DataService>(builder: (ctx, app, data, _) {
      final t = Tok.of(ctx);
      TrainRun? r;
      for (final x in data.runs) { if (x.id == runId) r = x; }
      if (r == null) {
        return Padding(padding: const EdgeInsets.all(32), child: Text(app.t('train_gone'), style: TextStyle(color: t.inkSoft)));
      }
      final line = data.line(r.lineId);
      final next = nextStation(data, r);
      final eta = next == null ? null : data.etaSeconds(r, next);
      final age = DateTime.now().difference(r.updatedAt).inSeconds.clamp(0, 9999);
      final inc = r.incidentState;
      final String headline;
      Color? headColor;
      if (inc == 'confirmed' || inc == 'likely') { headline = app.t('inc_stopped'); headColor = t.danger; }
      else if (inc == 'suspected') { headline = app.t('inc_maybe'); headColor = t.warn; }
      else if (r.isStopped) { headline = app.t('stopped'); }
      else { headline = app.t('moving'); }
      final kindText = switch (r.kind) {
        TrainKind.live => app.t('kind_live'),
        TrainKind.lastSeen => app.t('kind_lastseen'),
        TrainKind.estimated => app.t('kind_estimated'),
      };
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            LineBadge(line: line, fallbackId: r.lineId, size: 38),
            const SizedBox(width: 12),
            Expanded(child: Text(app.t('toward').replaceAll('{s}', towardName(app, data, r.lineId, r.direction)),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: t.ink, height: 1.15))),
          ]),
          const SizedBox(height: 14),
          Text(headline, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: headColor ?? t.ink)),
          const SizedBox(height: 4),
          Text('$kindText${r.kind == TrainKind.estimated ? '' : ' · ${app.t('seen_ago').replaceAll('{n}', '$age')}'}',
              style: TextStyle(color: t.inkSoft)),
          if (!r.lineConfirmed) ...[
            const SizedBox(height: 8),
            Text(app.t('line_unsure'), style: TextStyle(color: t.inkSoft, height: 1.35)),
          ],
          if (next != null) ...[
            const SizedBox(height: 18),
            Glass(
              radius: 20, shadow: false, padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(Icons.flag_rounded, color: line?.color ?? t.accent),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.t('next_stop'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: t.inkFaint)),
                  Text(next.name(app.lang), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: t.ink)),
                ])),
                if (r.kind == TrainKind.live && eta != null)
                  Text(etaText(app, eta), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: t.ink)),
              ]),
            ),
          ],
        ]),
      );
    });
  });
}

// ---------------------------------------------------------------------------------------------- notices
Future<void> showNoticeSheet(BuildContext context, List<ServiceNotice> notices) {
  return showGlassSheet(context, builder: (ctx) {
    final app = ctx.read<AppState>();
    final t = Tok.of(ctx);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.engineering_rounded, color: t.warn),
          const SizedBox(width: 10),
          Text(app.t('notice_title'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: t.ink)),
        ]),
        const SizedBox(height: 12),
        for (final n in notices) Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(n.text[app.lang]!.isEmpty ? n.text['fr']! : n.text[app.lang]!, style: TextStyle(fontSize: 16, height: 1.4, color: t.ink)),
        ),
      ]),
    );
  });
}

// ---------------------------------------------------------------------------------------------- location permission
/// Shown at every app start while location is not allowed (the first time with an explanation).
Future<void> showPermissionSheet(BuildContext context, {required bool blocked, required Future<void> Function() onAllowed}) {
  return showGlassSheet(context, builder: (ctx) {
    final app = ctx.read<AppState>();
    final t = Tok.of(ctx);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(shape: BoxShape.circle, color: t.accent.withAlpha(36)),
          child: Icon(Icons.my_location_rounded, color: t.accent, size: 28),
        ),
        const SizedBox(height: 16),
        Text(app.t('perm_title'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: t.ink)),
        const SizedBox(height: 8),
        Text(blocked ? app.t('perm_blocked') : app.t('perm_body'), style: TextStyle(fontSize: 16, height: 1.45, color: t.inkSoft)),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: () async {
            if (blocked) {
              await Geolocator.openAppSettings();
            } else {
              final p = await Geolocator.requestPermission();
              if (p == LocationPermission.whileInUse || p == LocationPermission.always) await onAllowed();
            }
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
          child: Text(blocked ? app.t('open_settings') : app.t('perm_allow')),
        ),
        const SizedBox(height: 4),
        Center(child: TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(app.t('not_now')))),
      ]),
    );
  });
}
