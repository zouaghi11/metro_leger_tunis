// ignore_for_file: depend_on_referenced_packages, implementation_imports
import 'dart:convert';
import 'package:vector_map_tiles_pmtiles/src/themes/v4/_package.dart' as v4;
import 'package:vector_map_tiles_pmtiles/vector_map_tiles_pmtiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';

/// Custom Vector Tile Theme replicating modern Google Maps aesthetics:
/// - Soft gray/white residential streets (#ffffff with #dadce0 casing)
/// - Yellow secondary and major arterial roads (#ffe082 with #fbc02d casing)
/// - Amber-orange expressways and motorways (#fbc02d with #f57c00 casing)
/// - Light sky-blue water bodies, rivers, and canals (#aad3df / #aadaff)
/// - Fresh pastel green parks, urban greenery, and natural reserves (#ceeed1)
/// - Distinct 2D building footprints (#e2e5e8 at 85% opacity)
/// - Clear, legible labels with clean halos for road names, neighborhoods, and towns
class GoogleMapsTheme {
  static Theme? _cachedLight;
  static Theme? _cachedDark;

  static Theme light() => _cachedLight ??= build(dark: false);
  static Theme dark() => _cachedDark ??= build(dark: true);

  static Map<String, Object> _deepCopy(Map<String, Object> map) =>
      (json.decode(json.encode(map)) as Map).cast<String, Object>();

  static Theme build({required bool dark}) {
    final baseLayers = dark ? v4.themeDark : v4.themeLight;
    final layers = <Map<String, Object>>[];

    for (final l in baseLayers) {
      final layer = _deepCopy(l);
      final id = layer['id'] as String;
      final paint = (layer['paint'] as Map?)?.cast<String, Object>() ??
          <String, Object>{};
      final layout = (layer['layout'] as Map?)?.cast<String, Object>() ??
          <String, Object>{};

      if (id == 'pois' ||
          id == 'places_subplace' ||
          id == 'roads_labels_minor') {
        layer['minzoom'] = 15;
      } else if (id.contains('roads_minor') && id.contains('casing')) {
        layer['minzoom'] = 14;
      }

      if (!dark) {
        // --- Light Mode (Google Maps Classic Modern Look) ---
        if (id == 'background' || id == 'earth') {
          paint['background-color'] = '#f1f3f4';
          paint['fill-color'] = '#f1f3f4';
        } else if (id == 'water') {
          paint['fill-color'] = '#aad3df';
        } else if (id.startsWith('water_stream') ||
            id.startsWith('water_river')) {
          paint['line-color'] = '#aad3df';
        } else if (id.startsWith('landuse_park') ||
            id.startsWith('landuse_urban_green') ||
            id.startsWith('landuse_wood') ||
            id.startsWith('landuse_scrub')) {
          paint['fill-color'] = '#ceeed1';
          paint['fill-opacity'] = 0.9;
        } else if (id == 'landuse_hospital') {
          paint['fill-color'] = '#f8ebeb';
        } else if (id == 'landuse_school') {
          paint['fill-color'] = '#fcf7e8';
        } else if (id == 'landuse_industrial') {
          paint['fill-color'] = '#eceff1';
        } else if (id == 'buildings') {
          paint['fill-color'] = '#e2e5e8';
          paint['fill-opacity'] = 0.85;
        } else if (id.contains('roads_major_casing') ||
            id.contains('roads_bridges_major_casing')) {
          paint['line-color'] = '#fbc02d'; // golden yellow-amber casing
        } else if (id == 'roads_major' ||
            id == 'roads_bridges_major' ||
            id == 'roads_tunnels_major') {
          paint['line-color'] = '#ffe082'; // warm yellow major road fill
        } else if (id.contains('roads_highway_casing') ||
            id.contains('roads_bridges_highway_casing')) {
          paint['line-color'] = '#f57c00'; // highway orange casing
        } else if (id == 'roads_highway' ||
            id == 'roads_bridges_highway' ||
            id == 'roads_tunnels_highway') {
          paint['line-color'] = '#fbc02d'; // highway amber fill
        } else if (id.contains('roads_minor_casing') ||
            id.contains('roads_bridges_minor_casing') ||
            id.contains('roads_minor_service_casing')) {
          paint['line-color'] = '#dadce0'; // clean soft gray casing
        } else if (id == 'roads_minor' ||
            id == 'roads_bridges_minor' ||
            id == 'roads_tunnels_minor') {
          paint['line-color'] = '#ffffff'; // white residential road fill
        } else if (id == 'roads_link' || id == 'roads_bridges_link') {
          paint['line-color'] = '#ffffff';
        } else if (id == 'roads_other' || id == 'roads_bridges_other') {
          paint['line-color'] = '#f1f3f4';
        }

        if (layout.containsKey('text-field')) {
          paint['text-halo-color'] = '#ffffff';
          paint['text-halo-width'] = 1.5;
          paint['text-halo-blur'] = 1;
          if (id.startsWith('water_')) {
            paint['text-color'] = '#3d6d8c';
          } else if (id.contains('major') || id.contains('highway')) {
            paint['text-color'] = '#202124';
          } else if (id.contains('place')) {
            paint['text-color'] = '#202124';
          } else {
            paint['text-color'] = '#4a4e52';
          }
        }
      } else {
        // --- Dark Mode (Google Maps Modern Dark Theme) ---
        if (id == 'background' || id == 'earth') {
          paint['background-color'] = '#1f2429';
          paint['fill-color'] = '#1f2429';
        } else if (id == 'water') {
          paint['fill-color'] = '#182b3a';
        } else if (id.startsWith('water_stream') ||
            id.startsWith('water_river')) {
          paint['line-color'] = '#182b3a';
        } else if (id.startsWith('landuse_park') ||
            id.startsWith('landuse_urban_green') ||
            id.startsWith('landuse_wood') ||
            id.startsWith('landuse_scrub')) {
          paint['fill-color'] = '#1c3326';
          paint['fill-opacity'] = 0.9;
        } else if (id == 'buildings') {
          paint['fill-color'] = '#2a3036';
          paint['fill-opacity'] = 0.85;
        } else if (id.contains('roads_major_casing') ||
            id.contains('roads_bridges_major_casing')) {
          paint['line-color'] = '#6d5a22';
        } else if (id == 'roads_major' ||
            id == 'roads_bridges_major' ||
            id == 'roads_tunnels_major') {
          paint['line-color'] = '#b89e47';
        } else if (id.contains('roads_highway_casing') ||
            id.contains('roads_bridges_highway_casing')) {
          paint['line-color'] = '#7c4314';
        } else if (id == 'roads_highway' ||
            id == 'roads_bridges_highway' ||
            id == 'roads_tunnels_highway') {
          paint['line-color'] = '#c97828';
        } else if (id.contains('roads_minor_casing') ||
            id.contains('roads_bridges_minor_casing')) {
          paint['line-color'] = '#262a30';
        } else if (id == 'roads_minor' ||
            id == 'roads_bridges_minor' ||
            id == 'roads_tunnels_minor') {
          paint['line-color'] = '#33383f';
        }

        if (layout.containsKey('text-field')) {
          paint['text-halo-color'] = '#181b1f';
          paint['text-halo-width'] = 1.5;
          paint['text-halo-blur'] = 1;
          if (id.startsWith('water_')) {
            paint['text-color'] = '#769db8';
          } else {
            paint['text-color'] = '#bdc1c6';
          }
        }
      }

      layer['paint'] = paint;
      if (layout.isNotEmpty) layer['layout'] = layout;
      layers.add(layer);
    }

    // Support landcover layer for green vegetation if available in planetiler PMTiles
    layers.insert(2, {
      'id': 'landcover_green',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'landcover',
      'filter': [
        'in',
        'kind',
        'wood',
        'forest',
        'grass',
        'scrub',
        'park',
        'tree',
        'garden'
      ],
      'paint': {
        'fill-color': dark ? '#1c3326' : '#ceeed1',
        'fill-opacity': 0.85,
      }
    });

    return ProtomapsThemes(
      sprites:
          'https://protomaps.github.io/basemaps-assets/sprites/v4/${dark ? "dark" : "light"}',
    ).build(layers);
  }
}
