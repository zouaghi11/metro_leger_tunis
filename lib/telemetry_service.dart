import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_state.dart';
import 'config.dart';
import 'data_service.dart';

enum SenderState { off, waitingForStation, sending, paused }

/// Fully passive sender with the "station gate":
///  * nothing is sent until the phone has been seen slow/stopped within 90 m of a served station;
///  * after that points are sent only while within 120 m of the track; 60 s farther away => gate closes again
///    (the phone must be seen in a station again). Buses/cars/walkers that never stop in a station never open the gate.
/// The server re-checks everything (never trust the client).
class TelemetryService extends ChangeNotifier {
  final SupabaseClient sb;
  final DataService data;
  final AppState app;
  TelemetryService(this.sb, this.data, this.app) {
    app.addListener(_scheduleAutoStart);
    locationTick.addListener(_scheduleAutoStart);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleAutoStart());
  }

  SenderState state = SenderState.off;
  String? message; // last user-facing problem (translation key)
  int sentPoints = 0;

  StreamSubscription<Position>? _sub;
  Timer? _flushTimer;
  final List<Map<String, dynamic>> _buf = [];
  final List<double> _recentSpeeds = [];
  String _lastActivity = 'unknown';
  DateTime? _farSince;
  bool _flushing = false;
  bool _checkingAutoStart = false;
  Future<bool>? _startFuture;

  void _scheduleAutoStart() {
    if (!app.consentAccepted || !app.shareEnabled ||
        state != SenderState.off || _checkingAutoStart) {
      return;
    }
    unawaited(_startIfPermitted());
  }

  Future<void> _startIfPermitted() async {
    if (_checkingAutoStart || state != SenderState.off ||
        !app.consentAccepted || !app.shareEnabled) {
      return;
    }
    _checkingAutoStart = true;
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        await start();
      }
    } finally {
      _checkingAutoStart = false;
    }
  }

  // ---------------------------------------------------------------- auth
  Future<void> ensureSession() async {
    if (sb.auth.currentSession == null) {
      await sb.auth.signInAnonymously();
      app.setAuthCreatedAt(DateTime.now().millisecondsSinceEpoch);
    }
  }

  /// New anonymous identity (daily, unless the user opted in to research retention).
  Future<void> _rotateIfOld() async {
    if (app.researchConsent) return;
    final age = DateTime.now().millisecondsSinceEpoch - app.authCreatedAtMs;
    if (app.authCreatedAtMs != 0 && age < Config.sessionMaxAge.inMilliseconds) return;
    try {
      await sb.auth.signOut();
      await sb.auth.signInAnonymously();
      app.setAuthCreatedAt(DateTime.now().millisecondsSinceEpoch);
    } catch (_) {/* keep the old session */}
  }

  // ---------------------------------------------------------------- start / stop
  Future<bool> start() async {
    final pending = _startFuture;
    if (pending != null) return pending;
    if (!app.consentAccepted || !app.shareEnabled) return false;
    final future = _startIfAllowed();
    _startFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_startFuture, future)) _startFuture = null;
    }
  }

  Future<bool> _startIfAllowed() async {
    message = null;
    if (!await Geolocator.isLocationServiceEnabled()) { message = 'gps_off'; notifyListeners(); return false; }
    final permission = await Geolocator.checkPermission();
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      message = 'perm_denied'; notifyListeners(); return false;
    }
    if (!app.consentAccepted || !app.shareEnabled) return false;
    await Permission.notification.request(); // Android 13+: needed to show the foreground-service notification
    try { await ensureSession(); await _rotateIfOld(); } catch (e) { message = 'offline'; notifyListeners(); return false; }
    if (!app.consentAccepted || !app.shareEnabled) return false;

    final settings = AndroidSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
      intervalDuration: const Duration(seconds: 2),
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: app.t('notif_title'),
        notificationText: app.t('notif_text'),
        enableWakeLock: true,
        setOngoing: true,
      ),
    );
    await _sub?.cancel();
    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(_onPosition, onError: (_) {});
    _flushTimer?.cancel();
    _flushTimer = Timer.periodic(Config.flushEvery, (_) => _flush());
    state = SenderState.waitingForStation;
    notifyListeners();
    return true;
  }

  Future<void> stop() async {
    await _sub?.cancel(); _sub = null;
    _flushTimer?.cancel(); _flushTimer = null;
    await _flush();
    _buf.clear();
    state = SenderState.off;
    app.setShare(false);
    notifyListeners();
  }

  // ---------------------------------------------------------------- position handling
  void _onPosition(Position p) {
    if (state == SenderState.off || state == SenderState.paused ||
        !app.consentAccepted || !app.shareEnabled) {
      return;
    }
    if (p.accuracy.isNaN || p.accuracy > Config.maxAccuracyM) return;
    final here = LatLng(p.latitude, p.longitude);
    final speed = (p.speed.isNaN || p.speed < 0) ? 0.0 : p.speed;

    if (state == SenderState.waitingForStation) {
      if (speed <= Config.armMaxSpeed && _nearServedStation(here) <= Config.armRadiusM) {
        state = SenderState.sending;
        _farSince = null;
        notifyListeners();
      } else {
        return; // not transmitted
      }
    }

    // sending: stay within reach of the track
    final d = data.distanceToAnyTrack(here);
    if (d > Config.disarmDistanceM) {
      _farSince ??= DateTime.now();
      if (DateTime.now().difference(_farSince!) > Config.disarmAfter) {
        state = SenderState.waitingForStation;
        _flush();
        notifyListeners();
      }
      return;
    }
    _farSince = null;
    _push(p, speed);
  }

  double _nearServedStation(LatLng p) {
    double best = double.infinity;
    for (final s in data.servedStationsAll) {
      final d = const Distance()(p, s.pos);
      if (d < best) best = d;
    }
    return best;
  }

  /// speed-based activity with hysteresis (a stopped phone inside a train stays 'still', a slow phone that was in a vehicle stays 'in_vehicle')
  String _activity(double speed) {
    _recentSpeeds.add(speed);
    if (_recentSpeeds.length > 5) _recentSpeeds.removeAt(0);
    final sorted = [..._recentSpeeds]..sort();
    final med = sorted[sorted.length ~/ 2];
    String a;
    if (med >= 2.5) {
      a = 'in_vehicle';
    } else if (_lastActivity == 'in_vehicle' && speed >= 1.0) {
      a = 'in_vehicle';
    } else if (med < 0.5) {
      a = 'still';
    } else {
      a = 'walking';
    }
    _lastActivity = a;
    return a;
  }

  void _push(Position p, double speed) {
    final heading = (p.heading.isNaN || p.heading < 0 || p.heading >= 360) ? null : double.parse(p.heading.toStringAsFixed(0));
    _buf.add({
      'ts': p.timestamp.toUtc().toIso8601String(),
      'lat': p.latitude,
      'lng': p.longitude,
      'accuracy_m': double.parse(p.accuracy.toStringAsFixed(1)),
      'speed_mps': double.parse(math.min(speed, 25.0).toStringAsFixed(2)),
      if (heading != null) 'heading_deg': heading,
      'activity': _activity(speed),
    });
    if (_buf.length > Config.bufferMax) _buf.removeRange(0, _buf.length - Config.bufferMax);
  }

  // ---------------------------------------------------------------- upload
  Future<void> _flush() async {
    if (_flushing || _buf.isEmpty ||
        !app.consentAccepted || !app.shareEnabled) {
      return;
    }
    _flushing = true;
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return;
      }
      if (!app.consentAccepted || !app.shareEnabled) {
        return;
      }
      await _rotateIfOld();
      if (!app.consentAccepted || !app.shareEnabled) {
        return;
      }
      final batch = _buf.take(Config.batchMax).toList();
      final res = await sb.rpc('ingest_telemetry', params: {'payload': batch});
      _buf.removeRange(0, batch.length);
      if (res is Map) {
        final acc = (res['accepted'] as num?)?.toInt() ?? 0;
        sentPoints += acc;
        final err = res['error'] as String?;
        if (err == 'daily_cap') { message = 'cap_reached'; state = SenderState.paused; }
        if (err == 'blocked') { state = SenderState.paused; }
      }
      notifyListeners();
    } catch (e) {
      // network / throttle: keep the points and retry on the next tick (buffer is capped)
    } finally {
      _flushing = false;
    }
  }

  /// "Delete my data": removes raw points + session server-side, then starts a fresh anonymous identity.
  Future<bool> deleteMyData() async {
    try {
      await ensureSession();
      await sb.rpc('delete_my_data');
      _buf.clear();
      sentPoints = 0;
      await sb.auth.signOut();
      await sb.auth.signInAnonymously();
      app.setAuthCreatedAt(DateTime.now().millisecondsSinceEpoch);
      app.setResearch(false);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setResearchConsent(bool on) async {
    try {
      await ensureSession();
      await sb.rpc('set_research_consent', params: {'p_on': on});
      app.setResearch(on);
    } catch (_) {/* keep the old value */}
  }

  @override
  void dispose() {
    app.removeListener(_scheduleAutoStart);
    locationTick.removeListener(_scheduleAutoStart);
    _sub?.cancel();
    _flushTimer?.cancel();
    super.dispose();
  }
}
