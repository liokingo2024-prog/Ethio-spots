part of 'main.dart';

class _TileFallback extends StatelessWidget {
  const _TileFallback();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .55),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: .25),
          width: .5,
        ),
      ),
    );
  }
}

class MapView extends StatefulWidget {
  final double latitude;
  final double longitude;
  final double height;
  final int zoom;
  final bool pickable;
  final ValueChanged<MapPoint>? onPick;
  const MapView({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height = 200,
    this.zoom = 14,
    this.pickable = false,
    this.onPick,
  });
  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  static const _tile = 256.0;
  static const _maxLat = 85.05112878;
  late double _lat = widget.latitude.clamp(-_maxLat, _maxLat).toDouble();
  late double _lng = widget.longitude;
  late int _zoom = widget.zoom.clamp(3, 18).toInt();
  int _pinchBaseZoom = 14;

  @override
  void didUpdateWidget(covariant MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _lat = widget.latitude.clamp(-_maxLat, _maxLat).toDouble();
      _lng = widget.longitude;
    }
  }

  double _world() => _tile * math.pow(2, _zoom).toDouble();

  double _latToY(double lat) {
    final r = lat * math.pi / 180;
    return (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2;
  }

  double _yToLat(double y) {
    final x = math.pi * (1 - 2 * y);
    return math.atan((math.exp(x) - math.exp(-x)) / 2) * 180 / math.pi;
  }

  Offset _toPixel(double lat, double lng) {
    final w = _world();
    return Offset((lng + 180) / 360 * w, _latToY(lat) * w);
  }

  MapPoint _fromPixel(Offset p) {
    final w = _world();
    final lng = ((p.dx / w * 360 - 180 + 180) % 360 + 360) % 360 - 180;
    return MapPoint(_yToLat(p.dy / w).clamp(-_maxLat, _maxLat).toDouble(), lng);
  }

  void _panBy(Offset delta) {
    final p = _fromPixel(_toPixel(_lat, _lng) - delta);
    _lat = p.latitude;
    _lng = p.longitude;
  }

  void _zoomBy(int step) =>
      setState(() => _zoom = (_zoom + step).clamp(3, 18).toInt());

  Widget _control(IconData icon, String tip, VoidCallback onTap) => Material(
    color: Theme.of(context).colorScheme.surface.withValues(alpha: .94),
    shape: const CircleBorder(),
    elevation: 1,
    child: IconButton(
      tooltip: tip,
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      onPressed: onTap,
      icon: Icon(icon),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 200.0;
          final n = 1 << _zoom;
          final origin = _toPixel(_lat, _lng) - Offset(w / 2, h / 2);
          final firstX = (origin.dx / _tile).floor();
          final lastX = ((origin.dx + w) / _tile).floor();
          final firstY = (origin.dy / _tile).floor().clamp(0, n - 1).toInt();
          final lastY = ((origin.dy + h) / _tile)
              .floor()
              .clamp(0, n - 1)
              .toInt();
          final tiles = <Widget>[];
          for (var y = firstY; y <= lastY; y++) {
            for (var x = firstX; x <= lastX; x++) {
              final tx = x % n;
              tiles.add(
                Positioned(
                  left: x * _tile - origin.dx,
                  top: y * _tile - origin.dy,
                  width: _tile,
                  height: _tile,
                  child: Image.network(
                    'https://tile.openstreetmap.org/$_zoom/$tx/$y.png',
                    key: ValueKey('tile-$_zoom-$tx-$y'),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.low,
                    errorBuilder: (context, error, stack) =>
                        const _TileFallback(),
                  ),
                ),
              );
            }
          }
          final marker =
              _toPixel(
                widget.latitude.clamp(-_maxLat, _maxLat).toDouble(),
                widget.longitude,
              ) -
              origin;
          final showMarker =
              marker.dx > -30 &&
              marker.dx < w + 30 &&
              marker.dy > -50 &&
              marker.dy < h + 40;
          return Listener(
            onPointerSignal: (event) {
              if (event is PointerScrollEvent) {
                _zoomBy(event.scrollDelta.dy > 0 ? -1 : 1);
              }
            },
            child: ClipRect(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: (_) => _pinchBaseZoom = _zoom,
                      onScaleUpdate: (d) {
                        final step = (math.log(d.scale) / math.ln2).round();
                        setState(() {
                          final target = (_pinchBaseZoom + step)
                              .clamp(3, 18)
                              .toInt();
                          if (target != _zoom) _zoom = target;
                          if (d.focalPointDelta != Offset.zero) {
                            _panBy(d.focalPointDelta);
                          }
                        });
                      },
                      onTapUp: widget.pickable
                          ? (d) {
                              final point = _fromPixel(
                                origin + d.localPosition,
                              );
                              setState(() {
                                _lat = point.latitude;
                                _lng = point.longitude;
                              });
                              widget.onPick?.call(point);
                            }
                          : null,
                      child: ColoredBox(
                        color: scheme.surfaceContainerHighest,
                        child: Stack(children: tiles),
                      ),
                    ),
                  ),
                  if (showMarker)
                    Positioned(
                      left: marker.dx - 23,
                      top: marker.dy - 46,
                      width: 46,
                      height: 46,
                      child: const IgnorePointer(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              size: 46,
                              color: Colors.white,
                            ),
                            Icon(
                              Icons.location_on_rounded,
                              size: 38,
                              color: Color(0xffd6453d),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      children: [
                        _control(
                          Icons.add_rounded,
                          'Zoom in',
                          () => _zoomBy(1),
                        ),
                        const SizedBox(height: 6),
                        _control(
                          Icons.remove_rounded,
                          'Zoom out',
                          () => _zoomBy(-1),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    right: 8,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 4,
                      children: [
                        if (widget.pickable)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surface.withValues(alpha: .92),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Tap to set your pin',
                              style: strong.copyWith(fontSize: 11),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: .84),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '© OpenStreetMap contributors',
                            style: TextStyle(
                              fontSize: 9,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class MapPickerPage extends StatefulWidget {
  final String title;
  final double latitude;
  final double longitude;
  const MapPickerPage({
    this.title = 'Shop location',
    super.key,
    required this.latitude,
    required this.longitude,
  });
  @override
  State<MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<MapPickerPage> {
  late double lat = widget.latitude;
  late double lng = widget.longitude;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: MapView(
              latitude: lat,
              longitude: lng,
              height: double.infinity,
              zoom: 14,
              pickable: true,
              onPick: (p) => setState(() {
                lat = p.latitude;
                lng = p.longitude;
              }),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Icon(
                    Icons.my_location_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${lat.toStringAsFixed(4)}° N, ${lng.toStringAsFixed(4)}° E',
                      style: strong.copyWith(fontSize: 13),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, MapPoint(lat, lng)),
                    child: const Text('Save pin'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
