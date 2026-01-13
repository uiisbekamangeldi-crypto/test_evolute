import '../../domain/value_objects/geo.dart';
import 'package:flutter/material.dart';

class ThematicPolygon {
  final Polygon geometry;
  final Color color;
  const ThematicPolygon({required this.geometry, required this.color});
}