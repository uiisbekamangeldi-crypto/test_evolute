import '../../domain/entities/pasture.dart';
import '../../core/utils/geojson_parser.dart';

class PastureModel extends Pasture {
  PastureModel({required super.id, super.name, required super.geometry});

  factory PastureModel.fromFeature(Map<String, dynamic> feature) {
    final props = feature['properties'] as Map<String, dynamic>? ?? {};
    dynamic rawId =
        props['id'] ?? props['gid'] ?? props['OBJECTID'] ?? props['pk'];
    rawId ??= _parseFeatureId(feature['id']);
    final id = _toInt(rawId);
    final name = (props['name'] ?? props['NAME'] ?? props['label'] ?? feature['id'])
        ?.toString();
    final geom = feature['geometry'] as Map<String, dynamic>? ?? {};
    final polygon = GeoJsonParser.polygonFromCoords(geom);
    return PastureModel(id: id, name: name, geometry: polygon);
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  static int? _parseFeatureId(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    final parts = s.split('.');
    return int.tryParse(parts.isNotEmpty ? parts.last : s);
  }
}