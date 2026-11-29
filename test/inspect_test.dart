import 'package:flutter_test/flutter_test.dart';
import 'package:metro_leger_live/config.dart';
import 'package:metro_leger_live/ui/map_theme.dart';

void main() {
  test('verify Config and GoogleMapsTheme', () {
    expect(
      Config.pmtilesUrl,
      equals('https://jjywmcmfjanrcdrwlpae.supabase.co/storage/v1/object/public/maps/tunis.pmtiles'),
    );

    final light = GoogleMapsTheme.light();
    final dark = GoogleMapsTheme.dark();
    expect(light.layers.isNotEmpty, isTrue);
    expect(dark.layers.isNotEmpty, isTrue);
  });
}
