import 'dart:ui';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Project constants loaded from environment variables (.env).
class Config {
  static String get supabaseUrl =>
      (dotenv.isInitialized && (dotenv.env['SUPABASE_URL']?.isNotEmpty ?? false)
          ? dotenv.env['SUPABASE_URL']
          : null) ??
      const String.fromEnvironment('SUPABASE_URL',
          defaultValue: 'https://jjywmcmfjanrcdrwlpae.supabase.co');

  static String get supabaseKey =>
      (dotenv.isInitialized && (dotenv.env['SUPABASE_ANON_KEY']?.isNotEmpty ?? false)
          ? dotenv.env['SUPABASE_ANON_KEY']
          : null) ??
      const String.fromEnvironment('SUPABASE_ANON_KEY',
          defaultValue: 'sb_publishable_tpJgCAnmhloNl_qk_geCMg_k9wTwGIs');

  static const userAgentPackage = 'tn.metroleger.live';

  /// Public URL of the Greater Tunis basemap (one .pmtiles file in a public Supabase Storage bucket).
  /// Leave empty until the file is uploaded: the app then shows tracks and stations on a plain background.
  static const pmtilesUrl =
      'https://jjywmcmfjanrcdrwlpae.supabase.co/storage/v1/object/public/maps/tunis.pmtiles';

  /// Fallback list if the `lines` table cannot be read (id, code, color).
  static const fallbackLines = <(int, String)>[(3, '3'), (4, '4'), (5, '5')];

  /// Line colours (used when the database has no colour for a line). Chosen to be distinguishable for colour-blind users too.
  static const lineColors = <int, Color>{
    3: Color(0xFFF59E0B), // amber
    4: Color(0xFF10B981), // emerald
    5: Color(0xFF3B82F6), // blue
  };

  // map
  static const tunisCenterLat = 36.8065, tunisCenterLng = 10.17;
  static const mapSouth = 36.70, mapWest = 10.00, mapNorth = 36.93, mapEast = 10.35;

  // sender
  static const armRadiusM = 90.0;       // must be stopped/slow this close to a served station to start sending
  static const armMaxSpeed = 2.0;       // m/s
  static const disarmDistanceM = 120.0; // farther than this from every track ...
  static const disarmAfter = Duration(seconds: 60); // ... for this long => stop sending
  static const maxAccuracyM = 30.0;     // same limit as the server
  static const flushEvery = Duration(seconds: 6);
  static const batchMax = 20;
  static const bufferMax = 200;
  static const sessionMaxAge = Duration(hours: 24); // anonymous id is rotated daily unless research consent is on

  // display
  static const maxExtrapolateSeconds = 12;
  static const maxExtrapolateSpeed = 15.0;
  static const avgSpeedForEta = 7.0;    // m/s, measured on the first real rides (incl. stops: ~25 km/h)
  static const shareStaleAfter = Duration(seconds: 90); // an observed train with no news this long is drawn as "estimated"
}
