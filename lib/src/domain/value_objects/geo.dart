class GeoPoint {
  final double lat;
  final double lon;
  const GeoPoint(this.lat, this.lon);
}

class Polygon {
  final List<List<GeoPoint>> rings;
  const Polygon(this.rings);
}