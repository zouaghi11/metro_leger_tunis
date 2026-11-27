import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'models.dart';

/// Reads the public tables (lines, stations, tracks, runs, incidents, notices) and keeps them fresh.
class DataService extends ChangeNotifier {
  final SupabaseClient sb;
  DataService(this.sb);

  List<LineInfo> lines = [];
  List<Station> stations = [];                 // all lines
  final Map<int, TrackLine> tracks = {};       // lineId -> centerline
  final Map<String, TrainRun> _runs = {};
  List<Incident> incidents = [];
  List<ServiceNotice> notices = [];
  DateTime? lastUpdate;
  bool online = true;
  bool staticLoaded = false;
  String? error;

  Timer? _poll;
  RealtimeChannel? _chan;
  bool _loading = false;

  List<TrainRun> get runs => _runs.values.toList();

  LineInfo? line(int id) {
    for (final l in lines) { if (l.id == id) return l; }
    return null;
  }

  TrackLine trackOf(int lineId) => tracks[lineId] ?? TrackLine([], []);

  List<Station> stationsOf(int lineId, {bool servedOnly = false}) =>
      stations.where((s) => s.lineId == lineId && (!servedOnly || s.served)).toList()..sort((a, b) => a.chainage.compareTo(b.chainage));

  List<Station> get servedStationsAll => stations.where((s) => s.served).toList();

  Future<void> init() async {
    await _loadStatic();
    await refresh();
    _subscribe();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
  }

  int _staticFails = 0;
  DateTime _nextStaticTry = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> _loadStatic() async {
    String? problem;
    try {
      try {
        final ls = await sb.from('lines').select().eq('enabled', true).order('id');
        lines = (ls as List).map((e) => LineInfo.fromJson(e as Map<String, dynamic>)).toList();
      } catch (e) {
        debugPrint('STATIC ERROR lines: $e');
        problem = 'lines: $e';
        lines = [for (final f in Config.fallbackLines)
          LineInfo.fromJson({'id': f.$1, 'code': f.$2, 'name_fr': 'Ligne ${f.$2}'})];
      }
      if (lines.isEmpty) {
        lines = [for (final f in Config.fallbackLines)
          LineInfo.fromJson({'id': f.$1, 'code': f.$2, 'name_fr': 'Ligne ${f.$2}'})];
      }
      final ids = lines.map((l) => l.id).toList();
      try {
        final st = await sb.from('stations').select().inFilter('line_id', ids).order('chainage_m');
        final out = <Station>[];
        for (final e in (st as List)) {
          try { out.add(Station.fromJson(e as Map<String, dynamic>)); } catch (err) { debugPrint('STATIC ERROR station row $e -> $err'); problem = 'station row: $err'; }
        }
        stations = out;
      } catch (e) {
        debugPrint('STATIC ERROR stations: $e');
        problem = 'stations: $e';
      }
      // each line on its own: one bad line must not hide the others; lines already loaded are never downloaded again
      for (final l in lines) {
        if (tracks[l.id] != null && !tracks[l.id]!.isEmpty) continue;
        try {
          final smp = await sb.rpc('centerline_samples_line', params: {'p_line': l.id, 'p_step': 10});
          tracks[l.id] = TrackLine.fromJson(smp as List<dynamic>);
        } catch (e) {
          debugPrint('STATIC ERROR track line ${l.id}: $e');
          problem = 'track ${l.id}: $e';
        }
      }
      staticLoaded = tracks.values.any((t) => !t.isEmpty) && stations.isNotEmpty;
    } catch (e) {
      debugPrint('STATIC ERROR: $e');
      problem = '$e';
    }
    final complete = lines.isNotEmpty && lines.every((l) => (tracks[l.id]?.isEmpty ?? true) == false) && stations.isNotEmpty;
    if (complete) { _staticFails = 0; } else {
      _staticFails++;
      // slow retry: 10 s, 20 s ... up to 60 s (was: every 5 s, re-downloading everything)
      _nextStaticTry = DateTime.now().add(Duration(seconds: (10 * _staticFails).clamp(10, 60)));
    }
    error = problem;
    notifyListeners();
  }

  void _subscribe() {
    _chan = sb
        .channel('live')
        .onPostgresChanges(
            event: PostgresChangeEvent.all, schema: 'public', table: 'active_train_runs',
            callback: (_) => refresh())
        .onPostgresChanges(
            event: PostgresChangeEvent.all, schema: 'public', table: 'run_incidents',
            callback: (_) => refresh())
        .subscribe();
  }

  int _tick = 0;

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final needStatic = !staticLoaded || (_staticFails > 0 && DateTime.now().isAfter(_nextStaticTry));
      if (needStatic) await _loadStatic();
      final rows = await sb.from('active_train_runs').select().neq('state', 'completed');
      final fresh = <String, TrainRun>{};
      for (final r in (rows as List)) {
        final n = TrainRun.fromJson(r as Map<String, dynamic>);
        final old = _runs[n.id];
        if (old != null && old.updatedAt == n.updatedAt) n.receivedAt = old.receivedAt; // unchanged row: keep animation clock
        fresh[n.id] = n;
      }
      _runs..clear()..addAll(fresh);
      final inc = await sb.from('run_incidents').select().isFilter('resolved_at', null);
      incidents = (inc as List).map((e) => Incident.fromJson(e as Map<String, dynamic>)).toList();
      if (_tick++ % 12 == 0) await _loadNotices(); // notices change rarely: about once a minute
      lastUpdate = DateTime.now();
      online = true;
      if (_staticFails == 0) error = null;
    } catch (e) {
      online = false;
      error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadNotices() async {
    try {
      final r = await sb.rpc('get_service_notices');
      notices = (r as List).map((e) => ServiceNotice.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {/* keep old */}
  }

  // ------------------------------------------------------------------ geometry helpers
  LatLng runPosition(TrainRun r) {
    final t = tracks[r.lineId];
    if (t == null || t.isEmpty) return const LatLng(Config.tunisCenterLat, Config.tunisCenterLng);
    return t.at(r.chainageNow(t.length));
  }

  /// Is this train on the given line's view?  A train whose line is not known yet (shared track) shows on every
  /// line whose track it is sitting on, so riders of any of those lines see it (drawn as "line not sure yet").
  bool runOnLine(TrainRun r, int lineId) {
    if (r.lineConfirmed) return r.lineId == lineId;
    final t = tracks[lineId];
    if (t == null || t.isEmpty) return false;
    return t.distanceTo(runPosition(r)) <= 30;
  }

  double distanceToAnyTrack(LatLng p) {
    double best = double.infinity;
    for (final t in tracks.values) {
      final d = t.distanceTo(p);
      if (d < best) best = d;
    }
    return best;
  }

  List<ServiceNotice> noticesFor(int lineId) => notices.where((n) => n.lineId == lineId).toList();

  /// Rough ETA in seconds for a LIVE run to reach [station] (null if it already passed it / goes away).
  double? etaSeconds(TrainRun r, Station station) {
    if (station.lineId != r.lineId && r.lineConfirmed) return null;
    final len = trackOf(station.lineId).length;
    final c = r.chainageNow(len);
    final d = r.direction == 0 ? station.chainage - c : c - station.chainage;
    if (d < -40) return null;
    return (d < 0 ? 0 : d) / Config.avgSpeedForEta;
  }

  /// the two served stations around a chainage (for highlighting an incident section)
  (double, double) bracket(int lineId, double c) {
    final st = stationsOf(lineId, servedOnly: true);
    var a = 0.0, b = trackOf(lineId).length;
    for (final s in st) {
      if (s.chainage <= c && s.chainage > a) a = s.chainage;
      if (s.chainage >= c && s.chainage < b) b = s.chainage;
    }
    return (a, b);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _chan?.unsubscribe();
    super.dispose();
  }
}
