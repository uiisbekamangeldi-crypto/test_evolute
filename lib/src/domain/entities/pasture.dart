import '../value_objects/geo.dart';

class Pasture {
  final int id;
  final String? name;
  final Polygon geometry;
  const Pasture({required this.id, this.name, required this.geometry});
}