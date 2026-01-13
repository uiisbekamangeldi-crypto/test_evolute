import 'package:flutter/material.dart';
import '../../data/datasources/pasture_local_data_source.dart';
import '../../data/repositories/pasture_repository_impl.dart';
import '../../domain/entities/pasture.dart';
import '../../domain/value_objects/geo.dart';
import '../../data/models/thematic_polygon.dart';
import '../../core/utils/geojson_parser.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../domain/usecases/get_all_pastures.dart';
import '../state/pasture_store.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late final PastureStore store;
  double scale = 1.0;
  Offset pan = Offset.zero;
  bool showLabels = true;
  List<ThematicPolygon> relief = const [];
  Pasture? selected;
  Size? viewportSize;

  @override
  void initState() {
    super.initState();
    final ds = PastureLocalDataSource('assets/data/pastures1.json');
    final repo = PastureRepositoryImpl(ds);
    store = PastureStore(GetAllPastures(repo));
    store.addListener(() => setState(() {}));
    Future.microtask(store.load);
    _loadRelief();
  }

  Future<void> _loadRelief() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/data/pastures1.json');
      final parsed = GeoJsonParser.parseThematic(jsonStr);
      relief = parsed;
      setState(() {});
    } catch (_) {
      relief = const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Карта пастбищ Казахстана'),
        actions: [
          IconButton(onPressed: store.load, icon: const Icon(Icons.download)),
          IconButton(onPressed: () => setState(() {}), icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () => setState(() => showLabels = !showLabels),
            icon: Icon(showLabels ? Icons.tag : Icons.tag_outlined),
            tooltip: 'Номера',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Chip(
              backgroundColor: Colors.white,
              label: Text('Пастбищ: ${store.items.length}',
                  style: const TextStyle(color: Colors.black)),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onPanUpdate: (d) => setState(() => pan += d.delta),
              child: Container(
                color: const Color(0xFFE8F5E9),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
                    return CustomPaint(
                      painter: _MapPainter(
                        store.items,
                        relief: relief,
                        scale: scale,
                        pan: pan,
                        showLabels: showLabels,
                        selected: selected,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 12,
            child: Card(
              color: Colors.white,
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text('Пастбищ: ${store.items.length}',
                    style: const TextStyle(color: Colors.black)),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 100,
            child: Column(
              children: [
                _ZoomButton(icon: Icons.add, onTap: () => setState(() => scale = (scale * 1.2).clamp(0.2, 10.0))),
                const SizedBox(height: 12),
                _ZoomButton(icon: Icons.remove, onTap: () => setState(() => scale = (scale / 1.2).clamp(0.2, 10.0))),
                const SizedBox(height: 12),
                _ZoomButton(icon: Icons.search, onTap: _openSearch),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Card(
              color: const Color(0xFFDFF2E1),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.grass, color: Colors.green),
                    const SizedBox(width: 8),
                    Text('Найдено пастбищ: ${store.items.length}'),
                    const Spacer(),
                    if (store.loading) const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSearch() async {
    final q = await showDialog<String>(
      context: context,
      builder: (context) {
        final c = TextEditingController();
        return AlertDialog(
          title: const Text('Поиск пастбища'),
          content: TextField(controller: c, keyboardType: TextInputType.text),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
            TextButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('Найти')),
          ],
        );
      },
    );
    if (q == null || q.isEmpty) return;
    _searchPasture(q);
  }

  void _searchPasture(String q) {
    Pasture? p;
    final id = int.tryParse(q);
    if (id != null) {
      try {
        p = store.items.firstWhere((e) => e.id == id);
      } catch (_) {}
    }
    p ??= store.items.firstWhere(
      (e) => (e.name ?? '').toLowerCase().contains(q.toLowerCase()),
      orElse: () => const Pasture(id: -1, name: null, geometry: Polygon([])),
    );
    if (p.id == -1) return;
    selected = p;
    _focusOnPasture(p);
  }

  void _focusOnPasture(Pasture p) {
    if (viewportSize == null || store.items.isEmpty) return;
    final w = viewportSize!.width;
    final h = viewportSize!.height;
    double minLat = double.infinity, minLon = double.infinity;
    double maxLat = -double.infinity, maxLon = -double.infinity;
    for (final ring in p.geometry.rings) {
      for (final pt in ring) {
        minLat = pt.lat < minLat ? pt.lat : minLat;
        minLon = pt.lon < minLon ? pt.lon : minLon;
        maxLat = pt.lat > maxLat ? pt.lat : maxLat;
        maxLon = pt.lon > maxLon ? pt.lon : maxLon;
      }
    }
    double gMinLat = double.infinity, gMinLon = double.infinity;
    double gMaxLat = -double.infinity, gMaxLon = -double.infinity;
    for (final x in store.items) {
      for (final r in x.geometry.rings) {
        for (final pt in r) {
          gMinLat = pt.lat < gMinLat ? pt.lat : gMinLat;
          gMinLon = pt.lon < gMinLon ? pt.lon : gMinLon;
          gMaxLat = pt.lat > gMaxLat ? pt.lat : gMaxLat;
          gMaxLon = pt.lon > gMaxLon ? pt.lon : gMaxLon;
        }
      }
    }
    final lonRange = gMaxLon - gMinLon;
    final latRange = gMaxLat - gMinLat;
    final baseK = (w / lonRange < h / latRange ? w / lonRange : h / latRange);
    final bboxLon = maxLon - minLon;
    final bboxLat = maxLat - minLat;
    final targetK = (w / bboxLon < h / bboxLat ? w / bboxLon : h / bboxLat) * 0.8;
    scale = (targetK / baseK).clamp(0.3, 10.0);
    final k = baseK * scale;
    final cx = (minLon + maxLon) / 2;
    final cy = (minLat + maxLat) / 2;
    final oxBase = (w - lonRange * k) / 2;
    final oyBase = (h - latRange * k) / 2;
    final panX = w / 2 - (cx - gMinLon) * k - oxBase;
    final panY = h - (cy - gMinLat) * k - h / 2 - oyBase;
    pan = Offset(panX, panY);
    setState(() {});
  }
}

class _ZoomButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ZoomButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(icon),
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  final List<Pasture> pastures;
  final List<ThematicPolygon> relief;
  final double scale;
  final Offset pan;
  final bool showLabels;
  final Pasture? selected;
  _MapPainter(this.pastures, {required this.relief, required this.scale, required this.pan, required this.showLabels, required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    if (pastures.isEmpty) return;
    final bounds = _bounds(pastures);
    final w = size.width;
    final h = size.height;
    final lonRange = bounds.maxLon - bounds.minLon;
    final latRange = bounds.maxLat - bounds.minLat;
    final s = (w / lonRange).clamp(0.0, double.infinity);
    final s2 = (h / latRange).clamp(0.0, double.infinity);
    final k = (s < s2 ? s : s2) * scale;
    final sx = k;
    final sy = k;
    final ox = (w - lonRange * k) / 2 + pan.dx;
    final oy = (h - latRange * k) / 2 + pan.dy;
    final pastureFill = Paint()..color = const Color(0xFF66BB6A).withOpacity(0.25)..style = PaintingStyle.fill;
    final pastureStroke = Paint()..color = const Color(0xFF2E7D32)..style = PaintingStyle.stroke..strokeWidth = 1.0;
    final reliefStroke = Paint()..color = const Color(0xFF8D6E63)..style = PaintingStyle.stroke..strokeWidth = 0.5;

    // Draw relief background first
    for (final t in relief) {
      for (final ring in t.geometry.rings) {
        final path = Path();
        for (int i = 0; i < ring.length; i++) {
          final pt = ring[i];
          final x = (pt.lon - bounds.minLon) * sx + ox;
          final y = h - (pt.lat - bounds.minLat) * sy + (-oy);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        final reliefFill = Paint()..color = t.color..style = PaintingStyle.fill;
        canvas.drawPath(path, reliefFill);
        canvas.drawPath(path, reliefStroke);
      }
    }

    final placed = <Rect>[];
    for (final p in pastures) {
      for (final ring in p.geometry.rings) {
        final path = Path();
        for (int i = 0; i < ring.length; i++) {
          final pt = ring[i];
          final x = (pt.lon - bounds.minLon) * sx + ox;
          final y = h - (pt.lat - bounds.minLat) * sy + (-oy);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        canvas.drawPath(path, pastureFill);
        canvas.drawPath(path, pastureStroke);
      }

      if (showLabels && scale >= 1.6) {
        final c = _polygonCenter(p.geometry.rings);
        final cx = (c.lon - bounds.minLon) * sx + ox;
        final cy = h - (c.lat - bounds.minLat) * sy + (-oy);
        final tp = TextPainter(
          text: TextSpan(text: '${p.id}', style: const TextStyle(color: Colors.black, fontSize: 12)),
          textDirection: TextDirection.ltr,
        )..layout();
        final rect = Rect.fromLTWH(cx - tp.width / 2, cy - tp.height / 2, tp.width, tp.height);
        bool collide = placed.any((r) => r.overlaps(rect));
        if (!collide) {
          tp.paint(canvas, Offset(rect.left, rect.top));
          placed.add(rect);
        }
      }
    }

    if (selected != null) {
      final hlStroke = Paint()..color = Colors.red..style = PaintingStyle.stroke..strokeWidth = 2.0;
      for (final ring in selected!.geometry.rings) {
        final path = Path();
        for (int i = 0; i < ring.length; i++) {
          final pt = ring[i];
          final x = (pt.lon - bounds.minLon) * sx + ox;
          final y = h - (pt.lat - bounds.minLat) * sy + (-oy);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        canvas.drawPath(path, hlStroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter oldDelegate) {
    return oldDelegate.pastures != pastures || oldDelegate.scale != scale;
  }

  static _Bounds _bounds(List<Pasture> items) {
    double minLat = double.infinity, minLon = double.infinity;
    double maxLat = -double.infinity, maxLon = -double.infinity;
    for (final p in items) {
      for (final ring in p.geometry.rings) {
        for (final pt in ring) {
          minLat = pt.lat < minLat ? pt.lat : minLat;
          minLon = pt.lon < minLon ? pt.lon : minLon;
          maxLat = pt.lat > maxLat ? pt.lat : maxLat;
          maxLon = pt.lon > maxLon ? pt.lon : maxLon;
        }
      }
    }
    return _Bounds(minLat, minLon, maxLat, maxLon);
  }

  static GeoPoint _polygonCenter(List<List<GeoPoint>> rings) {
    double lat = 0, lon = 0;
    int count = 0;
    for (final ring in rings) {
      for (final p in ring) {
        lat += p.lat;
        lon += p.lon;
        count++;
      }
    }
    if (count == 0) return const GeoPoint(0, 0);
    return GeoPoint(lat / count, lon / count);
  }
}

class _Bounds {
  final double minLat, minLon, maxLat, maxLon;
  _Bounds(this.minLat, this.minLon, this.maxLat, this.maxLon);
}