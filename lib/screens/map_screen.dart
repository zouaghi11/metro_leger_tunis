import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/foundation.dart' show kDebugMode, ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_map_tiles_pmtiles/vector_map_tiles_pmtiles.dart';
import '../app_state.dart';
import '../config.dart';
import '../data_service.dart';
import '../models.dart';
import '../telemetry_service.dart';
import '../ui/glass.dart';
import '../ui/map_theme.dart';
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

class _MapScreenState extends State<MapScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _map = MapController();
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2000));
  final ValueNotifier<LatLng?> _mePosition = ValueNotifier(null);
  Future<PmTilesVectorTileProvider>? _tiles;
  MapOptions? _mapOptions;
  bool? _optionsDark;
  DataService? _dataService;
  AppState? _appState;
  bool _mapReady = false;
  int? _fittedLine;
  int _lineId = 4;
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
    _startMe();
    locationTick.addListener(_startMe);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final data = context.read<DataService>();
    if (!identical(_dataService, data)) {
      _dataService?.removeListener(_syncPulse);
      _dataService = data..addListener(_syncPulse);
    }
    final app = context.read<AppState>();
    if (!identical(_appState, app)) {
      _appState?.removeListener(_syncPulse);
      _appState = app..addListener(_syncPulse);
    }
    _syncPulse();
  }

  void _syncPulse() {
    if (!mounted) return;
    final data = _dataService;
    final app = _appState;
    final hasVisibleTrain = data != null &&
        app != null &&
        data.runs.any((run) =>
            data.runOnLine(run, _lineId) &&
            (app.showEstimated || run.kind != TrainKind.estimated) &&
            (run.kind == TrainKind.live || run.incidentState != 'none'));
    if (data != null && _mapReady && _fittedLine != _lineId) {
      final lineId = _lineId;
      if (!data.trackOf(lineId).isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _fittedLine != lineId) _fitLine(lineId, data);
        });
      }
    }
    if (_me != null || hasVisibleTrain) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
    }
  }

  MapOptions _optionsFor(BuildContext context, bool dark) {
    if (_mapOptions != null && _optionsDark == dark) return _mapOptions!;
    _optionsDark = dark;
    return _mapOptions = MapOptions(
      initialCenter: const LatLng(Config.tunisCenterLat, Config.tunisCenterLng),
      initialZoom: 12,
      minZoom: 10,
      maxZoom: 18,
      backgroundColor: dark ? const Color(0xFF1F2429) : const Color(0xFFF1F3F4),
      interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
      onMapReady: () {
        _mapReady = true;
        final data = context.read<DataService>();
        final track = data.trackOf(_lineId);
        if (!track.isEmpty) _fitLine(_lineId, data);
      },
      onPositionChanged: (camera, _) {
        final previousZoom = _zoom;
        _zoom = camera.zoom;
        if ((previousZoom >= 13.4) != (_zoom >= 13.4) ||
            (previousZoom >= 15) != (_zoom >= 15)) {
          setState(() {});
        }
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _startMe();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    locationTick.removeListener(_startMe);
    _dataService?.removeListener(_syncPulse);
    _appState?.removeListener(_syncPulse);
    _pulse.dispose();
    _mePosition.dispose();
    _meSub?.cancel();
    super.dispose();
  }

  Future<void> _startMe() async {
    try {
      final p = await Geolocator.checkPermission();
      if (p != LocationPermission.whileInUse &&
          p != LocationPermission.always) {
        await _meSub?.cancel();
        _meSub = null;
        _me = null;
        _mePosition.value = null;
        _syncPulse();
        return;
      }
      if (_meSub != null) return;
      _meSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium, distanceFilter: 8),
      ).listen((pos) {
        if (mounted) {
          _me = LatLng(pos.latitude, pos.longitude);
          _mePosition.value = _me;
          _syncPulse();
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  // ------------------------------------------------------------------ camera
  void _flyTo(LatLng to, {double? zoom}) {
    if (!_mapReady) return;
    final from = _map.camera.center;
    final z0 = _map.camera.zoom, z1 = zoom ?? z0;
    final c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    final a = CurvedAnimation(parent: c, curve: Curves.easeInOutCubic);
    a.addListener(() {
      _map.move(
          LatLng(lerpDouble(from.latitude, to.latitude, a.value)!,
              lerpDouble(from.longitude, to.longitude, a.value)!),
          lerpDouble(z0, z1, a.value)!);
    });
    c.addStatusListener((s) {
      if (s == AnimationStatus.completed || s == AnimationStatus.dismissed) {
        c.dispose();
      }
    });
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
      r * i + sat,
      g * i,
      b * i,
      0,
      0,
      r * i,
      g * i + sat,
      b * i,
      0,
      0,
      r * i,
      g * i,
      b * i + sat,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ];
  }

  // ------------------------------------------------------------------ build
  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final lineId = context.select<AppState, int>((a) => a.selectedLine ?? 4);
    _lineId = lineId;
    _syncPulse();

    if (_mapReady && _fittedLine != lineId) {
      final data = context.read<DataService>();
      final tr = data.trackOf(lineId);
      if (!tr.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fitLine(lineId, data);
        });
      }
    }

    final bottomPad = MediaQuery.of(context).padding.bottom;
    final topPad = MediaQuery.of(context).padding.top;
    final navSpace = 68 + 12 + bottomPad + 12;

    return Stack(children: [
      // ------------------------------------------------------------- map
      Positioned.fill(
        child: FlutterMap(
          mapController: _map,
          options: _optionsFor(context, t.dark),
          children: [
            _BasemapLayer(tiles: _tiles),
            _TrackLayer(lineId: lineId, zoom: _zoom),
            _UncertaintyCircleLayer(lineId: lineId),
            _StationMarkersLayer(
                lineId: lineId,
                zoom: _zoom,
                onStationTap: (s) => showStationSheet(context, s)),
            _TrainMarkersLayer(
                lineId: lineId,
                pulse: _pulse,
                onTrainTap: (runId) => showTrainSheet(context, runId)),
            _MeMarkerLayer(position: _mePosition, pulse: _pulse),
          ],
        ),
      ),

      // ------------------------------------------------------------- top: line switcher + share state + notice
      Positioned(
        top: topPad + 10,
        left: 14,
        right: 14,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: _LineSwitcher(
                    lineId: lineId, onTap: () => showLineSheet(context))),
            const SizedBox(width: 10),
            _SharePill(onNeedPermission: widget.onNeedPermission),
          ]),
          _NoticeBanner(lineId: lineId),
          if (kDebugMode) _DebugErrorBanner(),
          _OfflineBanner(),
        ]),
      ),

      // ------------------------------------------------------------- bottom: controls + status card
      Positioned(
        left: 14,
        right: 14,
        bottom: navSpace,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => launchUrl(
                  Uri.parse('https://www.openstreetmap.org/copyright'),
                  mode: LaunchMode.externalApplication,
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color:
                        (t.dark ? Colors.black : Colors.white).withAlpha(180),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color:
                          (t.dark ? Colors.white : Colors.black).withAlpha(25),
                      width: 0.8,
                    ),
                  ),
                  child: Builder(builder: (ctx) {
                    final app = ctx.watch<AppState>();
                    return Text(
                      app.t('map_credit'),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: t.dark
                            ? const Color(0xFFB0B8C1)
                            : const Color(0xFF5F6368),
                      ),
                    );
                  }),
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Builder(builder: (ctx) {
                  final app = ctx.watch<AppState>();
                  return GlassIconButton(
                      icon: Icons.near_me_rounded,
                      label: app.t('my_location'),
                      blurEnabled: false,
                      onTap: () async {
                        await _startMe();
                        if (_me != null) {
                          _flyTo(_me!, zoom: 15.5);
                        } else {
                          widget.onNeedPermission();
                        }
                      });
                }),
                const SizedBox(height: 10),
                Builder(builder: (ctx) {
                  final app = ctx.watch<AppState>();
                  return GlassIconButton(
                      icon: Icons.zoom_out_map_rounded,
                      label: app.t('show_line'),
                      blurEnabled: false,
                      onTap: () =>
                          _fitLine(lineId, context.read<DataService>()));
                }),
              ]),
            ],
          ),
          const SizedBox(height: 12),
          _StatusCard(
            lineId: lineId,
            onIncidentTap: (inc) {
              final data = context.read<DataService>();
              final track = data.trackOf(lineId);
              _flyTo(track.at(inc.chainage), zoom: 15);
            },
          ),
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------------------------- layer sub-widgets
class _BasemapLayer extends StatefulWidget {
  final Future<PmTilesVectorTileProvider>? tiles;
  const _BasemapLayer({required this.tiles});
  @override
  State<_BasemapLayer> createState() => _BasemapLayerState();
}

class _BasemapLayerState extends State<_BasemapLayer> {
  PmTilesVectorTileProvider? _provider;
  TileProviders? _tileProviders;
  VectorTileLayer? _lightLayer;
  VectorTileLayer? _darkLayer;

  @override
  Widget build(BuildContext context) {
    final reduceEffects =
        context.select<AppState, bool>((a) => a.reduceEffects);
    if (widget.tiles == null || reduceEffects) return const SizedBox.shrink();

    final t = Tok.of(context);
    return FutureBuilder<PmTilesVectorTileProvider>(
      future: widget.tiles,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        if (!identical(_provider, snap.data)) {
          _provider = snap.data;
          _tileProviders = TileProviders({'protomaps': snap.data!});
          _lightLayer = VectorTileLayer(
            theme: GoogleMapsTheme.light(),
            tileProviders: _tileProviders!,
            maximumZoom: 18,
          );
          _darkLayer = VectorTileLayer(
            theme: GoogleMapsTheme.dark(),
            tileProviders: _tileProviders!,
            maximumZoom: 18,
          );
        }
        return t.dark ? _darkLayer! : _lightLayer!;
      },
    );
  }
}

class _TrackLayer extends StatelessWidget {
  final int lineId;
  final double zoom;
  const _TrackLayer({required this.lineId, required this.zoom});

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final (track, info, incidentSignature) =
        context.select<DataService, (TrackLine, LineInfo?, String)>((data) {
      final signature = data.incidents
          .where((incident) => incident.lineId == lineId)
          .map((incident) =>
              '${incident.id}:${incident.state}:${incident.chainage}')
          .join('|');
      return (data.trackOf(lineId), data.line(lineId), signature);
    });
    final data = context.read<DataService>();
    final color = info?.color ?? t.accent;
    final incidents = data.incidents.where((i) => i.lineId == lineId).toList();
    assert(incidentSignature ==
        incidents
            .map((incident) =>
                '${incident.id}:${incident.state}:${incident.chainage}')
            .join('|'));
    final points = zoom >= 15 ? track.pts : _simplifyTrack(track.pts, 5);

    final polylines = <Polyline>[];
    if (!track.isEmpty) {
      polylines.add(Polyline(
          points: points,
          strokeWidth: 10,
          color: t.dark ? const Color(0x66000000) : const Color(0xCCFFFFFF),
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round));
      polylines.add(Polyline(
          points: points,
          strokeWidth: 5.5,
          color: color,
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round));
      for (final inc in incidents) {
        final (a, b) = data.bracket(lineId, inc.chainage);
        final col = inc.state == 'suspected' ? t.warn : t.danger;
        final section = track.slice(a, b);
        final displaySection =
            zoom >= 15 ? section : _simplifyTrack(section, 5);
        polylines.add(Polyline(
            points: displaySection,
            strokeWidth: 12,
            color: col.withAlpha(70),
            strokeCap: StrokeCap.round));
        polylines.add(Polyline(
            points: displaySection,
            strokeWidth: 5.5,
            color: col,
            strokeCap: StrokeCap.round));
      }
    }
    return PolylineLayer(polylines: polylines);
  }
}

class _UncertaintyCircleLayer extends StatelessWidget {
  final int lineId;
  const _UncertaintyCircleLayer({required this.lineId});

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final info = data.line(lineId);
    final color = info?.color ?? t.accent;
    final runs = data.runs
        .where((r) =>
            data.runOnLine(r, lineId) &&
            (app.showEstimated || r.kind != TrainKind.estimated))
        .toList();

    final circles = <CircleMarker>[];
    for (final r in runs) {
      double? radius;
      if (r.kind == TrainKind.lastSeen) {
        final age =
            DateTime.now().difference(r.receivedAt).inSeconds.clamp(0, 300);
        radius = (50 + 7.0 * age).clamp(50, 600).toDouble();
      } else if (r.kind == TrainKind.estimated) {
        radius = 250;
      }
      if (radius != null) {
        circles.add(CircleMarker(
          point: data.runPosition(r),
          radius: radius,
          useRadiusInMeter: true,
          color: color.withAlpha(26),
          borderColor: color.withAlpha(90),
          borderStrokeWidth: 1,
        ));
      }
    }
    return CircleLayer(circles: circles);
  }
}

class _StationMarkersLayer extends StatelessWidget {
  final int lineId;
  final double zoom;
  final void Function(Station) onStationTap;
  const _StationMarkersLayer(
      {required this.lineId, required this.zoom, required this.onStationTap});

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final app = context.watch<AppState>();
    final line =
        context.select<DataService, LineInfo?>((data) => data.line(lineId));
    final allStations =
        context.select<DataService, List<Station>>((data) => data.stations);
    final info = line;
    final color = info?.color ?? t.accent;
    final stations = allStations
        .where((station) => station.lineId == lineId && station.served)
        .toList()
      ..sort((a, b) => a.chainage.compareTo(b.chainage));

    final showLabels = zoom >= 13.4;
    return MarkerLayer(
      markers: [
        for (final s in stations)
          Marker(
            point: s.pos,
            width: showLabels ? 150 : 34,
            height: 34,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => onStationTap(s),
              child: showLabels
                  ? Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                          StationDot(color: color, terminus: s.terminus),
                          Positioned(
                            top: 26,
                            left: 0,
                            right: 0,
                            child: Text(s.name(app.lang),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: t.dark
                                        ? Colors.white
                                        : const Color(0xFF0E1A1D),
                                    shadows: [
                                      Shadow(
                                          color: t.dark
                                              ? Colors.black
                                              : Colors.white,
                                          blurRadius: 4),
                                      Shadow(
                                          color: t.dark
                                              ? Colors.black
                                              : Colors.white,
                                          blurRadius: 2)
                                    ])),
                          ),
                        ])
                  : StationDot(color: color, terminus: s.terminus),
            ),
          ),
      ],
    );
  }
}

class _TrainMarkersLayer extends StatefulWidget {
  final int lineId;
  final Animation<double> pulse;
  final void Function(String runId) onTrainTap;
  const _TrainMarkersLayer(
      {required this.lineId, required this.pulse, required this.onTrainTap});

  @override
  State<_TrainMarkersLayer> createState() => _TrainMarkersLayerState();
}

class _TrainMarkersLayerState extends State<_TrainMarkersLayer> {
  Timer? _ticker;

  void _syncTicker(bool hasRuns) {
    if (hasRuns && _ticker == null) {
      _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (mounted) setState(() {});
      });
    } else if (!hasRuns) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final info = data.line(widget.lineId);
    final color = info?.color ?? t.accent;
    final runs = data.runs
        .where((r) =>
            data.runOnLine(r, widget.lineId) &&
            (app.showEstimated || r.kind != TrainKind.estimated))
        .toList();
    _syncTicker(runs.isNotEmpty);

    return MarkerLayer(
      markers: [
        for (final r in runs)
          Marker(
            point: data.runPosition(r),
            width: 56,
            height: 56,
            child: Semantics(
              button: true,
              label: app.t('toward').replaceAll(
                  '{s}', towardName(app, data, r.lineId, r.direction)),
              child: GestureDetector(
                onTap: () => widget.onTrainTap(r.id),
                child: RepaintBoundary(
                  child: TrainMarker(
                      color: data.line(r.lineId)?.color ?? color,
                      kind: r.kind,
                      incident: r.incidentState,
                      lineUnsure: !r.lineConfirmed,
                      pulse: widget.pulse),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MeMarkerLayer extends StatelessWidget {
  final ValueListenable<LatLng?> position;
  final Animation<double> pulse;
  const _MeMarkerLayer({required this.position, required this.pulse});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<LatLng?>(
        valueListenable: position,
        builder: (context, point, _) => point == null
            ? const SizedBox.shrink()
            : MarkerLayer(markers: [
                Marker(
                  point: point,
                  width: 44,
                  height: 44,
                  child: RepaintBoundary(child: MeDot(pulse: pulse)),
                ),
              ]),
      );
}

List<LatLng> _simplifyTrack(List<LatLng> points, double toleranceMeters) {
  if (points.length < 3 || toleranceMeters <= 0) return points;

  final referenceLatitude = points.first.latitude * math.pi / 180;
  final metersPerLongitudeDegree = 111320 * math.cos(referenceLatitude);
  const metersPerLatitudeDegree = 110574.0;
  final x = points
      .map((point) => point.longitude * metersPerLongitudeDegree)
      .toList();
  final y =
      points.map((point) => point.latitude * metersPerLatitudeDegree).toList();
  final keep = List<bool>.filled(points.length, false)
    ..[0] = true
    ..[points.length - 1] = true;
  final segments = <(int, int)>[(0, points.length - 1)];
  final toleranceSquared = toleranceMeters * toleranceMeters;

  while (segments.isNotEmpty) {
    final (start, end) = segments.removeLast();
    final dx = x[end] - x[start];
    final dy = y[end] - y[start];
    final lengthSquared = dx * dx + dy * dy;
    var farthestIndex = -1;
    var farthestDistanceSquared = toleranceSquared;

    for (var i = start + 1; i < end; i++) {
      final fraction = lengthSquared == 0
          ? 0.0
          : (((x[i] - x[start]) * dx + (y[i] - y[start]) * dy) / lengthSquared)
              .clamp(0.0, 1.0);
      final offsetX = x[i] - (x[start] + fraction * dx);
      final offsetY = y[i] - (y[start] + fraction * dy);
      final distanceSquared = offsetX * offsetX + offsetY * offsetY;
      if (distanceSquared > farthestDistanceSquared) {
        farthestDistanceSquared = distanceSquared;
        farthestIndex = i;
      }
    }

    if (farthestIndex != -1) {
      keep[farthestIndex] = true;
      segments
        ..add((start, farthestIndex))
        ..add((farthestIndex, end));
    }
  }

  return [
    for (var i = 0; i < points.length; i++)
      if (keep[i]) points[i],
  ];
}

class _NoticeBanner extends StatelessWidget {
  final int lineId;
  const _NoticeBanner({required this.lineId});
  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final app = context.watch<AppState>();
    final notices = context
        .select<DataService, List<ServiceNotice>>((data) => data.notices);
    final active = notices.where((notice) => notice.lineId == lineId).toList();
    if (active.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Pressable(
        onTap: () => showNoticeSheet(context, active),
        child: Glass(
          radius: 22,
          tint: t.warn,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(children: [
            Icon(Icons.engineering_rounded, color: t.warn, size: 22),
            const SizedBox(width: 10),
            Expanded(
                child: Text(
              active.first.text[app.lang]!.isEmpty
                  ? active.first.text['fr']!
                  : active.first.text[app.lang]!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13.5,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: t.ink),
            )),
          ]),
        ),
      ),
    );
  }
}

class _DebugErrorBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final err = context.select<DataService, String?>((d) => d.error);
    if (err == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GlassPill(
          blurEnabled: false,
          tint: t.warn,
          child: Text('DATA: $err',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w600, color: t.ink))),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    final online = context.select<DataService, bool>((d) => d.online);
    if (online) return const SizedBox.shrink();
    final app = context.watch<AppState>();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GlassPill(
          blurEnabled: false,
          tint: t.danger,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off_rounded, size: 18, color: t.ink),
            const SizedBox(width: 8),
            Flexible(
                child: Text(app.t('offline_banner'),
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: t.ink))),
          ])),
    );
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
    final t = Tok.of(context);
    final line =
        context.select<DataService, LineInfo?>((data) => data.line(lineId));
    final allStations =
        context.select<DataService, List<Station>>((data) => data.stations);
    final st = allStations
        .where((station) => station.lineId == lineId && station.served)
        .toList()
      ..sort((a, b) => a.chainage.compareTo(b.chainage));
    final sub = st.isEmpty
        ? ''
        : '${st.first.name(app.lang)} ↔ ${st.last.name(app.lang)}';
    return Semantics(
      button: true,
      label: app.t('change_line'),
      child: Pressable(
        onTap: onTap,
        child: Glass(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
          child: Row(children: [
            LineBadge(line: line, fallbackId: lineId, size: 38),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  Text(
                      app
                          .t('line_n')
                          .replaceAll('{n}', line?.code ?? '$lineId'),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: t.ink,
                          height: 1.1)),
                  if (sub.isNotEmpty)
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11.5, color: t.inkSoft, height: 1.2)),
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
    final (label, dot, icon) = !app.shareEnabled
        ? (app.t('sh_off'), t.inkFaint, Icons.sensors_off_rounded)
        : switch (tele.state) {
            SenderState.off =>
              (app.t('sh_enabled'), t.warn, Icons.sensors_rounded),
            SenderState.waitingForStation =>
              (app.t('sh_wait'), t.warn, Icons.sensors_rounded),
            SenderState.sending => (app.t('sh_on'), t.ok, Icons.sensors_rounded),
            SenderState.paused => (
                app.t('sh_paused'),
                t.warn,
                Icons.pause_circle_outline_rounded
              ),
          };
    return Semantics(
      button: true,
      label: app.t('share_title'),
      child: GlassPill(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        blurEnabled: false,
        onTap: () async {
          if (!app.shareEnabled) {
            app.setShare(true);
            final ok = await tele.start();
            if (!ok && context.mounted) {
              if (tele.message == 'perm_denied') {
                await onNeedPermission();
              } else if (tele.message != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(app.t(tele.message!))));
              }
            }
          } else {
            await tele.stop();
          }
        },
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: dot),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800, color: t.ink)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------- status card
class _StatusCard extends StatelessWidget {
  final int lineId;
  final void Function(Incident) onIncidentTap;
  const _StatusCard({required this.lineId, required this.onIncidentTap});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final data = context.watch<DataService>();
    final t = Tok.of(context);
    final runs = data.runs
        .where((r) =>
            data.runOnLine(r, lineId) &&
            (app.showEstimated || r.kind != TrainKind.estimated))
        .toList();
    final incidents = data.incidents.where((i) => i.lineId == lineId).toList();
    final loading = !data.staticLoaded;
    final hiddenEstimates = !app.showEstimated;

    String title, sub;
    IconData icon;
    Color accent;
    Incident? inc;
    final live = runs.where((r) => r.kind == TrainKind.live).length;
    final est = runs.where((r) => r.kind == TrainKind.estimated).length;

    if (loading) {
      title = app.t('loading');
      sub = '';
      icon = Icons.hourglass_top_rounded;
      accent = t.inkSoft;
    } else if (incidents.isNotEmpty) {
      inc = incidents.reduce(
          (a, b) => (a.state == 'suspected' && b.state != 'suspected') ? b : a);
      final st = data.stationsOf(lineId, servedOnly: true);
      Station? nearest;
      double best = 1e9;
      for (final s in st) {
        final d = (s.chainage - inc.chainage).abs();
        if (d < best) {
          best = d;
          nearest = s;
        }
      }
      final where = nearest?.name(app.lang) ?? '';
      final strong = inc.state != 'suspected';
      title = app
          .t(strong ? 'stopped_near' : 'maybe_stopped_near')
          .replaceAll('{s}', where);
      sub = app.t(strong ? 'stopped_sub' : 'maybe_sub');
      icon = Icons.warning_amber_rounded;
      accent = strong ? t.danger : t.warn;
    } else if (live > 0) {
      title = (live == 1 ? app.t('run_one') : app.t('run_many'))
          .replaceAll('{n}', '$live');
      sub = app.t('run_sub');
      icon = Icons.tram_rounded;
      accent = t.ok;
    } else if (est > 0) {
      title = app.t('est_only').replaceAll('{n}', '$est');
      sub = app.t('est_only_sub');
      icon = Icons.schedule_rounded;
      accent = t.inkSoft;
    } else {
      title = app.t('none_live');
      sub = hiddenEstimates ? app.t('none_live_sub') : app.t('none_live_sub2');
      icon = Icons.search_rounded;
      accent = t.inkSoft;
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      child: Pressable(
        onTap: inc == null ? null : () => onIncidentTap(inc!),
        child: Glass(
          radius: 28,
          tint: (incidents.isNotEmpty) ? accent : null,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: accent.withAlpha(40)),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(title,
                        key: ValueKey(title),
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: t.ink,
                            height: 1.2)),
                  ),
                  if (sub.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(sub,
                          style: TextStyle(
                              fontSize: 13, color: t.inkSoft, height: 1.3)),
                    ),
                ])),
          ]),
        ),
      ),
    );
  }
}
