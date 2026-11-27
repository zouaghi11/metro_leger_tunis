import 'dart:math' as math;
import 'dart:ui' show Color;
import 'package:latlong2/latlong.dart';
import 'config.dart';

class LineInfo {
  final int id;
  final String code;
  final String nameFr;
  final String? nameAr;
  final Color color;
  final double lengthM;
  LineInfo({required this.id, required this.code, required this.nameFr, this.nameAr, required this.color, required this.lengthM});

  factory LineInfo.fromJson(Map<String, dynamic> j) {
    final id = (j['id'] as num).toInt();
    return LineInfo(
      id: id,
      code: (j['code'] as String?) ?? '$id',
      nameFr: (j['name_fr'] as String?) ?? 'Ligne $id',
      nameAr: j['name_ar'] as String?,
      color: _hex(j['color'] as String?) ?? Config.lineColors[id] ?? const Color(0xFF64748B),
      lengthM: ((j['length_m'] as num?) ?? 0).toDouble(),
    );
  }

  static Color? _hex(String? s) {
    if (s == null) return null;
    final h = s.replaceAll('#', '').trim();
    if (h.length != 6) return null;
    final v = int.tryParse(h, radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }
}

class Station {
  final int lineId;
  final int no;
  final String nameFr;
  final String? nameAr;
  final double chainage;
  final LatLng pos;
  final bool served;
  final bool terminus;
  Station({required this.lineId, required this.no, required this.nameFr, this.nameAr, required this.chainage,
      required this.pos, required this.served, required this.terminus});

  factory Station.fromJson(Map<String, dynamic> j) => Station(
        lineId: (j['line_id'] as num).toInt(),
        no: (j['station_no'] as num).toInt(),
        nameFr: (j['name_fr'] as String),
        nameAr: j['name_ar'] as String?,
        chainage: (j['chainage_m'] as num).toDouble(),
        pos: LatLng((j['lat'] as num).toDouble(), (j['lon'] as num).toDouble()),
        served: (j['served'] as bool?) ?? true,
        terminus: (j['is_terminus'] as bool?) ?? false,
      );

  String name(String lang) => (lang == 'ar' && nameAr != null && nameAr!.isNotEmpty) ? nameAr! : _title(nameFr);

  static String _title(String s) {
    // "PLACE BARCELONE NORD" -> "Place Barcelone Nord" (keeps small words and numbers readable)
    return s.toLowerCase().split(' ').map((w) {
      if (w.isEmpty) return w;
      if (const {'de', 'la', 'el', 'du', 'des', 'et'}.contains(w)) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }
}

/// The centerline as chainage-indexed samples (from the server rpc centerline_samples_line).
class TrackLine {
  final List<double> ch;
  final List<LatLng> pts;
  TrackLine(this.ch, this.pts);
  bool get isEmpty => pts.isEmpty;
  double get length => ch.isEmpty ? 0 : ch.last;

  factory TrackLine.fromJson(List<dynamic> rows) {
    final list = rows.map((e) => e as Map<String, dynamic>).toList()
      ..sort((a, b) => (a['c'] as num).compareTo(b['c'] as num));
    return TrackLine(
      list.map((e) => (e['c'] as num).toDouble()).toList(),
      list.map((e) => LatLng((e['lat'] as num).toDouble(), (e['lng'] as num).toDouble())).toList(),
    );
  }

  LatLng at(double c) {
    if (pts.isEmpty) return const LatLng(Config.tunisCenterLat, Config.tunisCenterLng);
    if (c <= ch.first) return pts.first;
    if (c >= ch.last) return pts.last;
    var lo = 0, hi = ch.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (ch[mid] <= c) { lo = mid; } else { hi = mid; }
    }
    final f = (c - ch[lo]) / (ch[hi] - ch[lo]);
    return LatLng(pts[lo].latitude + (pts[hi].latitude - pts[lo].latitude) * f,
        pts[lo].longitude + (pts[hi].longitude - pts[lo].longitude) * f);
  }

  /// polyline between two chainages (for highlighting a track section)
  List<LatLng> slice(double c0, double c1) {
    if (pts.isEmpty) return const [];
    final a = math.min(c0, c1), b = math.max(c0, c1);
    final out = <LatLng>[at(a)];
    for (var i = 0; i < ch.length; i++) {
      if (ch[i] > a && ch[i] < b) out.add(pts[i]);
    }
    out.add(at(b));
    return out;
  }

  /// distance in metres from p to the polyline (equirectangular, fine at this scale)
  double distanceTo(LatLng p) {
    if (pts.length < 2) return double.infinity;
    final kx = 111320 * math.cos(p.latitude * math.pi / 180);
    const ky = 110574.0;
    double best = double.infinity;
    for (var i = 0; i < pts.length - 1; i++) {
      final ax = (pts[i].longitude - p.longitude) * kx, ay = (pts[i].latitude - p.latitude) * ky;
      final bx = (pts[i + 1].longitude - p.longitude) * kx, by = (pts[i + 1].latitude - p.latitude) * ky;
      final dx = bx - ax, dy = by - ay;
      final l2 = dx * dx + dy * dy;
      var t = l2 == 0 ? 0.0 : (-(ax * dx + ay * dy) / l2);
      t = t.clamp(0.0, 1.0);
      final qx = ax + t * dx, qy = ay + t * dy;
      final d = math.sqrt(qx * qx + qy * qy);
      if (d < best) best = d;
    }
    return best;
  }
}

/// What the rider should understand about a train.
enum TrainKind {
  live,       // seen by phones very recently
  lastSeen,   // seen by phones, no fresh news: position is a guess
  estimated,  // timetable only, no phone has confirmed it
}

class TrainRun {
  final String id;
  final int lineId;
  final int direction; // 0 = toward the far terminus (increasing chainage), 1 = toward Place de Barcelone Nord
  final String origin;
  final String state;
  final String incidentState;
  final double chainage;
  final double speed;
  final double confidence;
  final DateTime updatedAt;
  final bool lineConfirmed;
  DateTime receivedAt; // client clock when this row last changed (used for smooth extrapolation)

  TrainRun({required this.id, required this.lineId, required this.direction, required this.origin, required this.state,
      required this.incidentState, required this.chainage, required this.speed,
      required this.confidence, required this.updatedAt, required this.lineConfirmed, required this.receivedAt});

  factory TrainRun.fromJson(Map<String, dynamic> j) => TrainRun(
        id: j['id'] as String,
        lineId: (j['line_id'] as num).toInt(),
        direction: (j['direction'] as num).toInt(),
        origin: j['origin'] as String,
        state: j['state'] as String,
        incidentState: (j['incident_state'] as String?) ?? 'none',
        chainage: (j['chainage_m'] as num).toDouble(),
        speed: ((j['speed_mps'] as num?) ?? 0).toDouble(),
        confidence: ((j['confidence'] as num?) ?? 0).toDouble(),
        updatedAt: DateTime.parse(j['updated_at'] as String),
        lineConfirmed: (j['line_confirmed'] as bool?) ?? true,
        receivedAt: DateTime.now(),
      );

  TrainKind get kind {
    if (origin != 'observed') return TrainKind.estimated;
    return state == 'live_verified' ? TrainKind.live : TrainKind.lastSeen;
  }

  bool get isStopped => speed < 0.8;

  /// chainage now: server value + speed x elapsed (capped), moving live trains only
  double chainageNow(double lengthM) {
    if (kind != TrainKind.live || speed < 1.5) return chainage;
    final dt = DateTime.now().difference(receivedAt).inMilliseconds / 1000.0;
    final d = math.min(speed, Config.maxExtrapolateSpeed) * math.min(dt, Config.maxExtrapolateSeconds.toDouble());
    final c = chainage + (direction == 0 ? d : -d);
    return c.clamp(0.0, lengthM);
  }
}

class Incident {
  final String id;
  final String? runId;
  final int lineId;
  final double chainage;
  final String state; // suspected | likely | confirmed
  final DateTime firstSeenAt;
  final int evidenceSessions;
  Incident({required this.id, this.runId, required this.lineId, required this.chainage, required this.state,
      required this.firstSeenAt, required this.evidenceSessions});

  factory Incident.fromJson(Map<String, dynamic> j) => Incident(
        id: j['id'] as String,
        runId: j['run_id'] as String?,
        lineId: (j['line_id'] as num).toInt(),
        chainage: (j['chainage_m'] as num).toDouble(),
        state: j['state'] as String,
        firstSeenAt: DateTime.parse(j['first_seen_at'] as String),
        evidenceSessions: ((j['evidence_sessions'] as num?) ?? 0).toInt(),
      );
}

class ServiceNotice {
  final int lineId;
  final String kind; // single_track | suspended
  final bool active;
  final DateTime? validFrom;
  final Map<String, String> text;
  ServiceNotice({required this.lineId, required this.kind, required this.active, this.validFrom, required this.text});

  factory ServiceNotice.fromJson(Map<String, dynamic> j) => ServiceNotice(
        lineId: (j['line_id'] as num).toInt(),
        kind: j['kind'] as String,
        active: (j['active'] as bool?) ?? false,
        validFrom: j['valid_from'] == null ? null : DateTime.tryParse(j['valid_from'] as String),
        text: {
          'fr': (j['fr'] as String?) ?? '',
          'ar': (j['ar'] as String?) ?? '',
          'en': (j['en'] as String?) ?? '',
        },
      );
}
