import 'dart:async';
import 'dart:ui' show lerpDouble;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_map_tiles_pmtiles/vector_map_tiles_pmtiles.dart';
import '../app_state.dart';
import '../config.dart';
import '../data_service.dart';
import '../models.dart';
import '../telemetry_service.dart';
import '../ui/glass.dart';
import '../ui/sheets.dart';
import '../ui/tokens.dart';
import '../ui/widgets.dart';

class MapScreen extends StatefulWidget {
  /// called when the rider taps the share pill and location is not allowed yet
  final Future<void> Function() onNeedPermission;
  const MapScreen({super.key, required this.onNeedPermission});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  final _map = MapController();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat();
  Timer? _glide; // 5 redraws/s: smooth gliding, light on battery
  Future<PmTilesVectorTileProvider>? _tiles;
  dynamic _themeLight, _themeDark; // vector_tile_renderer Theme (name clashes with Flutter's Theme widget)
  bool _mapReady = false;
  int? _fittedLine;
  double _zoom = 12;
  LatLng? _me;
  StreamSubscription<Position>? _meSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Config.pmtilesUrl.isNotEmpty) {
      _tiles = PmTilesVectorTileProvider.fromSource(Config.pmtilesUrl);
    }
    _glide = Timer.periodic(const Duration(milliseconds: 200), (_) { if (mounted) setState(() {}); });
    _startMe();
    locationTick.addListener(_startMe);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { if (s == AppLifecycleState.resumed) _startMe(); }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    locationTick.removeListener(_startMe);
    _glide?.cancel(); _pulse.dispose(); _meSub?.cancel();
    super.dispose();
  }

  Future<void> _startMe() async {
    try {
      final p = await Geolocator.checkPermission();
      if (p != LocationPermission.whileInUse && p != LocationPermission.always) { await _meSub?.cancel(); _meSub = null; _me = null; return; }
      if (_meSub != null) return;
      _meSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, distanceFilter: 8),
      ).listen((pos) { if (mounted) setState(() => _me = LatLng(pos.latitude, pos.longitude)); }, onError: (_) {});
    } catch (_) {}
  }

  // ------------------------------------------------------------------ camera
  void _flyTo(LatLng to, {double? zoom}) {
    if (!_mapReady) return;
    final from = _map.camera.center;
    final z0 = _map.camera.zoom, z1 = zoom ?? z0;
    final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    final a = CurvedAnimation(parent: c, curve: Curves.easeInOutCubic);
    a.addListener(() {
      _map.move(LatLng(lerpDouble(from.latitude, to.latitude, a.value)!, lerpDouble(from.longitude, to.longitude, a.value)!),
          lerpDouble(z0, z1, a.value)!);
    });
    c.addStatusListener((s) { if (s == AnimationStatus.completed || s == AnimationStatus.dismissed) c.dispose(); });
    c.forward();
  }

  void _fitLine(int lineId, DataService data) {
    final tr = data.trackOf(lineId);
    if (!_mapReady || tr.isEmpty) return;
    _map.fitCamera(CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(tr.pts),
      padding: const EdgeInsets.fromLTRB(36, 170, 36, 330),
    ));
    _fittedLine = lineId;
  }

  static const _calmBasemap = false;

  /// Colour matrix that keeps `sat` of the original saturation (1 = unchanged, 0 = grey).
  static List<double> _calm(double sat) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final i = 1 - sat;
    return <double>[
      r * i + sat, g * i, b * i, 0, 0,
      r * i, g * i + sat, b * i, 0, 0,
      r * i, g * i, b * i + sat, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  // ------------------------------------------------------------------ build
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final t = Tok.of(context);
    final lineId = app.selectedLine ?? (data.lines.isEmpty ? 4 : data.lines.first.id);
    final info = data.line(lineId);
    final color = info?.color ?? t.accent;
    final track = data.trackOf(lineId);
    final stations = data.stationsOf(lineId, servedOnly: true);

    if (_mapReady && _fittedLine != lineId && !track.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _fitLine(lineId, data); });
    }

    final runs = data.runs
        .where((r) => data.runOnLine(r, lineId) && (app.showEstimated || r.kind != TrainKind.estimated))
        .toList();
    final incidents = data.incidents.where((i) => i.lineId == lineId).toList();

    // ---- uncertainty rings: last-seen and estimated trains are an AREA, not a point
    final circles = <CircleMarker>[];
    for (final r in runs) {
      double? radius;
      if (r.kind == TrainKind.lastSeen) {
        final age = DateTime.now().difference(r.receivedAt).inSeconds.clamp(0, 300);
        radius = (50 + 7.0 * age).clamp(50, 600).toDouble();
      } else if (r.kind == TrainKind.estimated) {
        radius = 250;
      }
      if (radius != null) {
        circles.add(CircleMarker(
          point: data.runPosition(r), radius: radius, useRadiusInMeter: true,
          color: color.withAlpha(26), borderColor: color.withAlpha(90), borderStrokeWidth: 1,
        ));
      }
    }

    final polylines = <Polyline>[];
    if (!track.isEmpty) {
      polylines.add(Polyline(points: track.pts, strokeWidth: 10, color: t.dark ? const Color(0x66000000) : const Color(0xCCFFFFFF),
          strokeCap: StrokeCap.round, strokeJoin: StrokeJoin.round));
      polylines.add(Polyline(points: track.pts, strokeWidth: 5.5, color: color,
          strokeCap: StrokeCap.round, strokeJoin: StrokeJoin.round));
      for (final inc in incidents) {
        final (a, b) = data.bracket(lineId, inc.chainage);
        final col = inc.state == 'suspected' ? t.warn : t.danger;
        polylines.add(Polyline(points: track.slice(a, b), strokeWidth: 12, color: col.withAlpha(70), strokeCap: StrokeCap.round));
        polylines.add(Polyline(points: track.slice(a, b), strokeWidth: 5.5, color: col, strokeCap: StrokeCap.round));
      }
    }

    final showLabels = _zoom >= 13.4;
    final markers = <Marker>[
      for (final s in stations)
        Marker(
          point: s.pos, width: showLabels ? 150 : 34, height: 34,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => showStationSheet(context, s),
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              StationDot(color: color, terminus: s.terminus),
              if (showLabels) Positioned(
                top: 26, left: 0, right: 0,
                child: Text(s.name(app.lang), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: t.dark ? Colors.white : const Color(0xFF0E1A1D),
                        shadows: [Shadow(color: t.dark ? Colors.black : Colors.white, blurRadius: 4), Shadow(color: t.dark ? Colors.black : Colors.white, blurRadius: 2)])),
              ),
            ]),
          ),
        ),
      for (final r in runs)
        Marker(
          point: data.runPosition(r), width: 56, height: 56,
          child: Semantics(
            button: true,
            label: app.t('toward').replaceAll('{s}', towardName(app, data, r.lineId, r.direction)),
            child: GestureDetector(
              onTap: () => showTrainSheet(context, r.id),
              child: TrainMarker(color: data.line(r.lineId)?.color ?? color, kind: r.kind, incident: r.incidentState,
                  lineUnsure: !r.lineConfirmed, pulse: _pulse),
            ),
          ),
        ),
      if (_me != null) Marker(point: _me!, width: 44, height: 44, child: MeDot(pulse: _pulse)),
    ];

    final bottomPad = MediaQuery.of(context).padding.bottom;
    final topPad = MediaQuery.of(context).padding.top;
    final navSpace = 68 + 12 + bottomPad + 12;
    final active = data.noticesFor(lineId);

    return Stack(children: [
      // ------------------------------------------------------------- map
      Positioned.fill(
        child: FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: const LatLng(Config.tunisCenterLat, Config.tunisCenterLng),
            initialZoom: 12,
            minZoom: 10, maxZoom: 18,
            backgroundColor: t.dark ? const Color(0xFF0F1519) : const Color(0xFFE9EEF0),
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
            onMapReady: () { _mapReady = true; if (!track.isEmpty) _fitLine(lineId, data); },
            onPositionChanged: (cam, _) {
              final labels = cam.zoom >= 13.4;
              if (labels != (_zoom >= 13.4)) {
                setState(() => _zoom = cam.zoom);
              } else {
                _zoom = cam.zoom;
              }
            },
          ),
          children: [
            if (_tiles != null && !app.reduceEffects)
              FutureBuilder<PmTilesVectorTileProvider>(
                future: _tiles,
                builder: (context, snap) {
                  if (!snap.hasData) return const SizedBox.shrink();
                  _themeLight ??= ProtomapsThemes.light();
                  _themeDark ??= ProtomapsThemes.dark();
                  final layer = VectorTileLayer(
                    theme: t.dark ? _themeDark! : _themeLight!,
                    tileProviders: TileProviders({'protomaps': snap.data!}),
                  );
                  // The colour filter repaints the whole map every frame: OFF unless _calmBasemap is switched on.
                  return _calmBasemap
                      ? ColorFiltered(colorFilter: ColorFilter.matrix(_calm(t.dark ? 0.55 : 0.38)), child: layer)
                      : layer;
                },
              ),
            PolylineLayer(polylines: polylines),
            CircleLayer(circles: circles),
            MarkerLayer(markers: markers),
          ],
        ),
      ),

      // ------------------------------------------------------------- top: line switcher + share state + notice
      Positioned(
        top: topPad + 10, left: 14, right: 14,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: _LineSwitcher(lineId: lineId, onTap: () => showLineSheet(context))),
            const SizedBox(width: 10),
            _SharePill(onNeedPermission: widget.onNeedPermission),
          ]),
          if (active.isNotEmpty) ...[
            const SizedBox(height: 10),
            Pressable(
              onTap: () => showNoticeSheet(context, active),
              child: Glass(
                radius: 22, tint: t.warn, padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(children: [
                  Icon(Icons.engineering_rounded, color: t.warn, size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Text(
                    active.first.text[app.lang]!.isEmpty ? active.first.text['fr']! : active.first.text[app.lang]!,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w600, color: t.ink),
                  )),
                ]),
              ),
            ),
          ],
          if (kDebugMode && data.error != null) ...[
            const SizedBox(height: 10),
            GlassPill(tint: t.warn, child: Text('DATA: ${data.error}', maxLines: 3, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: t.ink))),
          ],
          if (!data.online) ...[
            const SizedBox(height: 10),
            GlassPill(tint: t.danger, child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.cloud_off_rounded, size: 18, color: t.ink), const SizedBox(width: 8),
              Flexible(child: Text(app.t('offline_banner'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.ink))),
            ])),
          ],
        ]),
      ),

      // ------------------------------------------------------------- bottom: controls + status card
      Positioned(
        left: 14, right: 14, bottom: navSpace,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              GlassIconButton(icon: Icons.near_me_rounded, label: app.t('my_location'), onTap: () async {
                await _startMe();
                if (_me != null) { _flyTo(_me!, zoom: 15.5); }
                else { widget.onNeedPermission(); }
              }),
              const SizedBox(height: 10),
              GlassIconButton(icon: Icons.zoom_out_map_rounded, label: app.t('show_line'), onTap: () => _fitLine(lineId, data)),
            ]),
          ),
          const SizedBox(height: 12),
          _StatusCard(
            lineId: lineId, runs: runs, incidents: incidents,
            loading: !data.staticLoaded, hiddenEstimates: !app.showEstimated,
            onIncidentTap: (inc) => _flyTo(track.at(inc.chainage), zoom: 15),
          ),
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------------------------- header pieces
class _LineSwitcher extends StatelessWidget {
  final int lineId;
  final VoidCallback onTap;
  const _LineSwitcher({required this.lineId, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final t = Tok.of(context);
    final line = data.line(lineId);
    final st = data.stationsOf(lineId, servedOnly: true);
    final sub = st.isEmpty ? '' : '${st.first.name(app.lang)} ↔ ${st.last.name(app.lang)}';
    return Semantics(
      button: true, label: app.t('change_line'),
      child: Pressable(
        onTap: onTap,
        child: Glass(
          radius: 30, padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
          child: Row(children: [
            LineBadge(line: line, fallbackId: lineId, size: 38),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(app.t('line_n').replaceAll('{n}', line?.code ?? '$lineId'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: t.ink, height: 1.1)),
              if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: t.inkSoft, height: 1.2)),
            ])),
            Icon(Icons.unfold_more_rounded, color: t.inkSoft, size: 22),
          ]),
        ),
      ),
    );
  }
}

class _SharePill extends StatelessWidget {
  final Future<void> Function() onNeedPermission;
  const _SharePill({required this.onNeedPermission});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final tele = context.watch<TelemetryService>();
    final t = Tok.of(context);
    final (label, dot, icon) = switch (tele.state) {
      SenderState.off => (app.t('sh_off'), t.inkFaint, Icons.sensors_off_rounded),
      SenderState.waitingForStation => (app.t('sh_wait'), t.warn, Icons.sensors_rounded),
      SenderState.sending => (app.t('sh_on'), t.ok, Icons.sensors_rounded),
      SenderState.paused => (app.t('sh_paused'), t.warn, Icons.pause_circle_outline_rounded),
    };
    return Semantics(
      button: true, label: app.t('share_title'),
      child: GlassPill(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        onTap: () async {
          if (tele.state == SenderState.off) {
            final ok = await tele.start();
            if (!ok && context.mounted) {
              if (tele.message == 'perm_denied') { await onNeedPermission(); }
              else if (tele.message != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.t(tele.message!))));
              }
            }
          } else {
            await tele.stop();
          }
        },
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: dot),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: t.ink)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------- status card
class _StatusCard extends StatelessWidget {
  final int lineId;
  final List<TrainRun> runs;
  final List<Incident> incidents;
  final bool loading;
  final bool hiddenEstimates;
  final void Function(Incident) onIncidentTap;
  const _StatusCard({required this.lineId, required this.runs, required this.incidents, required this.loading,
      required this.hiddenEstimates, required this.onIncidentTap});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final t = Tok.of(context);
    String title, sub;
    IconData icon;
    Color accent;
    Incident? inc;
    final live = runs.where((r) => r.kind == TrainKind.live).length;
    final est = runs.where((r) => r.kind == TrainKind.estimated).length;

    if (loading) {
      title = app.t('loading'); sub = ''; icon = Icons.hourglass_top_rounded; accent = t.inkSoft;
    } else if (incidents.isNotEmpty) {
      inc = incidents.reduce((a, b) => (a.state == 'suspected' && b.state != 'suspected') ? b : a);
      final st = data.stationsOf(lineId, servedOnly: true);
      Station? nearest;
      double best = 1e9;
      for (final s in st) {
        final d = (s.chainage - inc.chainage).abs();
        if (d < best) { best = d; nearest = s; }
      }
      final where = nearest?.name(app.lang) ?? '';
      final strong = inc.state != 'suspected';
      title = app.t(strong ? 'stopped_near' : 'maybe_stopped_near').replaceAll('{s}', where);
      sub = app.t(strong ? 'stopped_sub' : 'maybe_sub');
      icon = Icons.warning_amber_rounded;
      accent = strong ? t.danger : t.warn;
    } else if (live > 0) {
      title = (live == 1 ? app.t('run_one') : app.t('run_many')).replaceAll('{n}', '$live');
      sub = app.t('run_sub'); icon = Icons.tram_rounded; accent = t.ok;
    } else if (est > 0) {
      title = app.t('est_only').replaceAll('{n}', '$est'); sub = app.t('est_only_sub');
      icon = Icons.schedule_rounded; accent = t.inkSoft;
    } else {
      title = app.t('none_live'); sub = hiddenEstimates ? app.t('none_live_sub') : app.t('none_live_sub2');
      icon = Icons.search_rounded; accent = t.inkSoft;
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic,
      child: Pressable(
        onTap: inc == null ? null : () => onIncidentTap(inc!),
        child: Glass(
          radius: 28, tint: (incidents.isNotEmpty) ? accent : null, padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(shape: BoxShape.circle, color: accent.withAlpha(40)),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(title, key: ValueKey(title), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: t.ink, height: 1.2)),
              ),
              if (sub.isNotEmpty) Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(sub, style: TextStyle(fontSize: 13, color: t.inkSoft, height: 1.3)),
              ),
            ])),
          ]),
        ),
      ),
    );
  }
}
