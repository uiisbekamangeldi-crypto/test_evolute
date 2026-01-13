import 'package:flutter/services.dart' show rootBundle;
import '../../core/utils/geojson_parser.dart';
import '../models/pasture_model.dart';

class PastureLocalDataSource {
  final String assetPath;
  PastureLocalDataSource(this.assetPath);

  Future<List<PastureModel>> loadAll() async {
    final json = await rootBundle.loadString(assetPath);
    return GeoJsonParser.parsePastures(json);
  }
}