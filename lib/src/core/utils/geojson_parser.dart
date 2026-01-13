import 'dart:convert';
import '../../domain/value_objects/geo.dart';
import '../../data/models/pasture_model.dart';
import 'package:flutter/material.dart';
import '../../data/models/thematic_polygon.dart';

class GeoJsonParser {
  static List<PastureModel> parsePastures(String geoJson) {
    final root = json.decode(geoJson);
    final features = root['features'] as List? ?? [];
    return features
        .map((f) => PastureModel.fromFeature(f as Map<String, dynamic>))
        .toList();
  }

  static Polygon polygonFromCoords(Map<String, dynamic> geom) {
    final type = geom['type'] as String? ?? '';
    final coords = geom['coordinates'];
    if (type == 'Polygon') {
      final rings = (coords as List)
          .map((r) => (r as List)
              .map((p) => GeoPoint((p as List)[1] * 1.0, p[0] * 1.0))
              .toList())
          .toList();
      return Polygon(rings);
    }
    if (type == 'MultiPolygon') {
      final polys = (coords as List);
      final List<List<GeoPoint>> rings = [];
      for (final poly in polys) {
        for (final r in (poly as List)) {
          final ringPoints = (r as List)
              .map((p) => GeoPoint((p as List)[1] * 1.0, p[0] * 1.0))
              .toList();
          rings.add(ringPoints);
        }
      }
      return Polygon(rings);
    }
    return const Polygon([]);
  }

  static List<ThematicPolygon> parseThematic(String geoJson) {
    final root = json.decode(geoJson);
    final features = root['features'] as List? ?? [];
    final List<ThematicPolygon> out = [];
    for (final f in features) {
      final feature = f as Map<String, dynamic>;
      final geom = feature['geometry'] as Map<String, dynamic>? ?? {};
      final polygon = polygonFromCoords(geom);
      final props = feature['properties'] as Map<String, dynamic>? ?? {};
      final color = _colorFromProps(props);
      out.add(ThematicPolygon(geometry: polygon, color: color));
    }
    return out;
  }

  static Color _colorFromProps(Map<String, dynamic> props) {
    final dynamic c = props['color'] ?? props['fill'] ?? props['clr'] ?? props['fillColor'];
    if (c is String) {
      final s = c.trim();
      if (s.startsWith('#')) {
        return _fromHex(s);
      }
      if (s.startsWith('rgb')) {
        final nums = s.replaceAll(RegExp('[^0-9,]'), '').split(',');
        if (nums.length >= 3) {
          return Color.fromARGB(255, int.parse(nums[0]), int.parse(nums[1]), int.parse(nums[2]));
        }
      }
    }
    // Numeric thematic value
    final v = (props['relief'] ?? props['elevation'] ?? props['ndvi'] ?? props['value']);
    final ridRaw = props['relief_id'] ?? props['zone_id'];
    final rid = _toInt(ridRaw);
    if (v is num) {
      final x = v.toDouble();
      if (props.containsKey('ndvi')) {
        // NDVI palette (green tones)
        if (x < 0.1) return const Color(0xFFECE0C8);
        if (x < 0.2) return const Color(0xFFDAE6B8);
        if (x < 0.3) return const Color(0xFFBEE7A1);
        if (x < 0.4) return const Color(0xFF9EDB86);
        return const Color(0xFF6AC86B);
      } else {
        // Elevation palette (sand -> brown)
        if (x < 300) return const Color(0xFFF2E1B3);
        if (x < 600) return const Color(0xFFE8D197);
        if (x < 1000) return const Color(0xFFD9B878);
        if (x < 1600) return const Color(0xFFC29A61);
        return const Color(0xFF9A6F3A);
      }
    }
    // Relief categories mapping
    if (rid != null) {
      switch (rid % 8) {
        case 0:
          return const Color(0xFFF3E5AB); // wheat (равнины)
        case 1:
          return const Color(0xFFE6D096); // light tan (холмы)
        case 2:
          return const Color(0xFFD7C49E); // sand
        case 3:
          return const Color(0xFFCCB08A); // steppe
        case 4:
          return const Color(0xFFBFA07A); // semi-desert
        case 5:
          return const Color(0xFFA8865D); // foothills
        case 6:
          return const Color(0xFF8C6B45); // mountains
        default:
          return const Color(0xFFF2E1B3);
      }
    }
    // Category mapping by group/class/subtype when numeric not present
    final gid = _toInt(props['group_id']) ?? _toInt(props['class_id']) ?? _toInt(props['subtype_id']);
    if (gid != null) {
      // Approximate palette: sand -> tan -> light green -> green
      switch (gid % 12) {
        case 0:
          return const Color(0xFFF3E5AB);
        case 1:
          return const Color(0xFFE6D096);
        case 2:
          return const Color(0xFFD7C49E);
        case 3:
          return const Color(0xFFCCB08A);
        case 4:
          return const Color(0xFFBFA07A);
        case 5:
          return const Color(0xFFA8865D);
        case 6:
          return const Color(0xFF9CAF7C);
        case 7:
          return const Color(0xFF8BCB88);
        case 8:
          return const Color(0xFF76C47A);
        case 9:
          return const Color(0xFF64B96A);
        case 10:
          return const Color(0xFF58A55D);
        default:
          return const Color(0xFFF2E1B3);
      }
    }
    // Fallback gentle sand
    return const Color(0xFFF2E1B3);
  }

  static Color _fromHex(String hex) {
    var h = hex.replaceFirst('#', '');
    if (h.length == 6) h = 'FF$h';
    return Color(int.parse(h, radix: 16));
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}