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
  final VoidCallback? onToggleFullScreen;
  final bool fullScreen;
  final Widget? routeButton;
  final MapPoint? start;
  final List<MapPoint> road;
  final String destinationLabel;
  final ValueChanged<MapPoint>? onPick;
  final void Function(MapPoint point, double accuracy)? onMyLocation;
  final void Function(MapPoint point, double accuracy)? onCoarseLocation;
  final MapPoint? myLocation;
  final bool showPin;
  final bool personalPin;
  const MapView({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height = 200,
    this.zoom = 14,
    this.pickable = false,
    this.onToggleFullScreen,
    this.fullScreen = false,
    this.routeButton,
    this.onPick,
    this.onMyLocation,
    this.onCoarseLocation,
    this.myLocation,
    this.showPin = true,
    this.personalPin = false,
    this.start,
    this.road = const [],
    this.destinationLabel = 'Shop',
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
  Size? _fitted;
  bool locating = false;
  int _selection = 0;
  MapPoint? _fix;
  double? _accuracy;

  // No GPS means the browser guesses from the network. Fixes coarser than
  // this (IP-based ones can be hundreds of kilometres off) are not used as a
  // pin at all; the user places their spot on the map instead.
  static const _maxUsableAccuracy = 3000.0;

  // Without GPS the browser estimates from Wi-Fi or IP, which can land many
  // kilometres away, so the map widens until the accuracy radius fits.
  static int _fixZoom(MapPoint point, double accuracy) {
    if (accuracy <= 30) return 16;
    final equator =
        156543.03392 * math.cos(point.latitude * math.pi / 180);
    return (math.log(equator * 70 / accuracy) / math.ln2)
        .floor()
        .clamp(3, 16)
        .toInt();
  }

  Future<void> _locate() async {
    if (locating) return;
    final saved = widget.myLocation;
    if (saved != null) {
      setState(() {
        _fitted = null;
        _lat = saved.latitude;
        _lng = saved.longitude;
        _fix = saved;
        _accuracy = null;
        _zoom = 16;
      });
      if (widget.onMyLocation case final onMyLocation?) {
        onMyLocation(saved, 0);
      } else {
        widget.onPick?.call(saved);
      }
      return;
    }
    final selection = _selection;
    setState(() => locating = true);
    String? error;
    try {
      // Browser geolocation prompts on the first call, including on browsers
      // without the separate Permissions API.
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled()) {
          throw const LocationServiceDisabledException();
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          throw const PermissionDeniedException(null);
        }
      }
      const limit = Duration(seconds: 15);
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: limit,
        ),
      ).timeout(limit);
      final point = MapPoint.validated(position.latitude, position.longitude);
      if (point == null) throw const FormatException();
      final accuracy = position.accuracy.isFinite && position.accuracy > 0
          ? position.accuracy
          : 0.0;
      if (!mounted ||
          selection != _selection ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      if (accuracy > _maxUsableAccuracy) {
        if (widget.onCoarseLocation case final onCoarse?) {
          onCoarse(point, accuracy);
        } else {
          error =
              'Your browser only knows your location within '
              '${accuracyLabel(accuracy)}. Zoom in and tap the map to set '
              'your pin.';
        }
        return;
      }
      setState(() {
        _fitted = null;
        _lat = point.latitude;
        _lng = point.longitude;
        _fix = point;
        _accuracy = accuracy;
        _zoom = _fixZoom(point, accuracy);
      });
      if (widget.onMyLocation case final onMyLocation?) {
        onMyLocation(point, accuracy);
      } else {
        widget.onPick?.call(point);
      }
    } on PermissionDeniedException {
      error = 'Allow location access in settings or choose a pin manually.';
    } on LocationServiceDisabledException {
      error = 'Turn on location services or choose a pin manually.';
    } on TimeoutException {
      error = 'Location timed out. Try again or choose a pin manually.';
    } catch (_) {
      error = 'Location unavailable. Try again or choose a pin manually.';
    } finally {
      if (mounted) {
        setState(() => locating = false);
        if (error != null &&
            selection == _selection &&
            ModalRoute.of(context)?.isCurrent != false) {
          message(context, error);
        }
      }
    }
  }

  void _pick(MapPoint point) {
    _selection++;
    setState(() {
      _lat = point.latitude;
      _lng = point.longitude;
      _fix = null;
      _accuracy = null;
    });
    widget.onPick?.call(point);
  }

  // Fit the entire road, including detours. Leave room for the controls on
  // the right and the attribution below. Keep manual pans until refitted.
  void _fitRoute(Size size) {
    final start = widget.start;
    if (start == null || _fitted == size) return;
    _fitted = size;
    _zoom = 0;
    final destination = _toPixel(widget.latitude, widget.longitude);
    var bounds = Rect.fromPoints(
      destination,
      _toPixel(start.latitude, start.longitude),
    );
    for (final point in widget.road) {
      final p = _toPixel(point.latitude, point.longitude);
      bounds = bounds.expandToInclude(Rect.fromPoints(p, p));
    }
    final top = widget.routeButton == null ? 0.0 : 52.0;
    final scale = math.min(
      math.max(1.0, size.width - 108) / math.max(.0001, bounds.width),
      math.max(1.0, size.height - 90 - top) / math.max(.0001, bounds.height),
    );
    _zoom = (math.log(scale) / math.ln2).floor().clamp(0, 18);
    final center = _fromPixel(
      bounds.center * (1 << _zoom).toDouble() + Offset(25, -top / 2),
    );
    _lat = center.latitude;
    _lng = center.longitude;
  }

  int get _minZoom => widget.start == null ? 3 : 0;

  @override
  void didUpdateWidget(covariant MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.zoom != widget.zoom) _zoom = widget.zoom;
    if (oldWidget.start?.latitude != widget.start?.latitude ||
        oldWidget.start?.longitude != widget.start?.longitude ||
        oldWidget.road != widget.road ||
        oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _fitted = null;
      if (oldWidget.start != null && widget.start == null) {
        _zoom = widget.zoom;
        _fix = null;
        _accuracy = null;
      }
      _lat = widget.latitude.clamp(-_maxLat, _maxLat).toDouble();
      _lng = widget.longitude;
      final start = widget.start;
      if (start != null &&
          _fix != null &&
          (start.latitude != _fix!.latitude ||
              start.longitude != _fix!.longitude)) {
        _fix = null;
        _accuracy = null;
      }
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
    return Offset(
      (lng + 180) / 360 * w,
      _latToY(lat.clamp(-_maxLat, _maxLat)) * w,
    );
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
      setState(() => _zoom = (_zoom + step).clamp(_minZoom, 18).toInt());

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

  Widget _accuracyCircle(Offset center, double radius) => Positioned(
    left: center.dx - radius,
    top: center.dy - radius,
    width: radius * 2,
    height: radius * 2,
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _startColor.withValues(alpha: .12),
          border: Border.all(
            color: _startColor.withValues(alpha: .55),
            width: 1.5,
          ),
        ),
      ),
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
          _fitRoute(Size(w, h));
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
                    headers: kIsWeb
                        ? null
                        : const {
                            'User-Agent':
                                'EthioSpots/1.0 (+https://github.com/liokingo2024-prog/Ethio-spots)',
                          },
                    key: ValueKey('tile-$_zoom-$x-$y'),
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
          Offset project(MapPoint p) =>
              _toPixel(p.latitude, p.longitude) - origin;
          final start = widget.start == null ? null : project(widget.start!);
          final fix = _fix;
          final accuracy = _accuracy;
          final fixRadius = fix == null || accuracy == null || accuracy <= 0
              ? 0.0
              : accuracy /
                    (156543.03392 *
                        math.cos(fix.latitude * math.pi / 180) /
                        (1 << _zoom));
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
                              .clamp(_minZoom, 18)
                              .toInt();
                          if (target != _zoom) _zoom = target;
                          if (d.focalPointDelta != Offset.zero) {
                            _panBy(d.focalPointDelta);
                          }
                        });
                        if (widget.pickable &&
                            d.focalPointDelta != Offset.zero) {
                          _selection++;
                          widget.onPick?.call(MapPoint(_lat, _lng));
                        }
                      },
                      onTapUp: widget.pickable
                          ? (d) {
                              final point = _fromPixel(
                                origin + d.localPosition,
                              );
                              _pick(point);
                            }
                          : null,
                      child: ColoredBox(
                        color: scheme.surfaceContainerHighest,
                        child: Stack(children: tiles),
                      ),
                    ),
                  ),
                  if (fix != null && fixRadius >= 8 && fixRadius <= 1200)
                    _accuracyCircle(project(fix), fixRadius),
                  if (start != null) ...[
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _RoutePainter(
                            start,
                            marker,
                            widget.road.map(project).toList(),
                          ),
                        ),
                      ),
                    ),
                    _routePin(start, 'You', _startColor),
                    _routePin(marker, widget.destinationLabel, pine),
                  ] else if (showMarker && widget.personalPin)
                    _routePin(marker, 'You', _startColor)
                  else if (showMarker && widget.showPin)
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
                  if (widget.routeButton case final button?)
                    Positioned(
                      left: 10,
                      top: 10,
                      right: 60,
                      child: Align(alignment: Alignment.topLeft, child: button),
                    ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      children: [
                        if (widget.onToggleFullScreen case final toggle?) ...[
                          _control(
                            widget.fullScreen
                                ? Icons.fullscreen_exit_rounded
                                : Icons.fullscreen_rounded,
                            widget.fullScreen
                                ? 'Exit full screen'
                                : 'Full screen',
                            toggle,
                          ),
                          const SizedBox(height: 6),
                        ],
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
                        if (widget.onMyLocation != null || widget.pickable) ...[
                          const SizedBox(height: 6),
                          Material(
                            color: scheme.surface,
                            shape: const CircleBorder(),
                            elevation: 2,
                            child: IconButton(
                              tooltip: 'My location',
                              visualDensity: VisualDensity.compact,
                              color: scheme.primary,
                              onPressed: locating ? null : _locate,
                              icon: locating
                                  ? const SizedBox.square(
                                      dimension: 19,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.my_location_rounded,
                                      size: 21,
                                    ),
                            ),
                          ),
                        ],
                        if (start != null) ...[
                          const SizedBox(height: 6),
                          _control(
                            Icons.fit_screen_rounded,
                            'Fit route',
                            () => setState(() => _fitted = null),
                          ),
                        ],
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
                        if (accuracy != null && accuracy > 0)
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
                              accuracyLabel(accuracy),
                              style: strong.copyWith(fontSize: 11),
                            ),
                          ),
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
  final bool forRoute;
  final int zoom;
  final MapPoint? myLocation;
  final String? note;
  const MapPickerPage({
    this.forRoute = false,
    this.title = 'Shop location',
    this.zoom = 14,
    this.myLocation,
    this.note,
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
      appBar: pageAppBar(context, title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: MapView(
              latitude: lat,
              longitude: lng,
              height: double.infinity,
              zoom: widget.zoom,
              myLocation: widget.myLocation,
              pickable: true,
              onPick: (p) => setState(() {
                lat = p.latitude;
                lng = p.longitude;
              }),
            ),
          ),
          if (widget.forRoute)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                'Showing a driving route shares both pins with OSRM.',
              ),
            ),
          if (widget.note case final note?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(note, style: Theme.of(context).textTheme.bodySmall),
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
                      MapPoint(lat, lng).label,
                      style: strong.copyWith(fontSize: 13),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, MapPoint(lat, lng)),
                    child: Text(widget.forRoute ? 'Show route' : 'Save pin'),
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

const _startColor = Color(0xff2259bf);

String accuracyLabel(double meters) => meters < 1000
    ? '±${meters.round()} m'
    : '±${(meters / 1000).toStringAsFixed(meters < 10000 ? 1 : 0)} km';

Widget _routePin(Offset point, String label, Color color) => Positioned(
  left: point.dx,
  top: point.dy - 31,
  child: IgnorePointer(
    child: FractionalTranslation(
      translation: const Offset(-.5, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: color,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: strong.copyWith(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1,
                ),
              ),
            ),
          ),
          Container(width: 4, height: 5, color: color),
        ],
      ),
    ),
  ),
);

class _RoutePainter extends CustomPainter {
  final Offset start, end;
  final List<Offset> road;
  const _RoutePainter(this.start, this.end, this.road);

  @override
  void paint(Canvas canvas, Size size) {
    final line = Path();
    // Clip before generating dashes, even if both pins are far offscreen.
    void dashed(Offset a, Offset b) {
      final length = (b - a).distance;
      if (length == 0) return;
      final unit = (b - a) / length;
      final middle = (size.center(Offset.zero) - a);
      final closest = middle.dx * unit.dx + middle.dy * unit.dy;
      final radius = size.longestSide + 20;
      final first = math.max(0, ((closest - radius) / 14).floor());
      for (
        var i = first * 14.0;
        i < math.min(closest + radius, length);
        i += 14
      ) {
        final p = a + unit * i;
        final q = a + unit * math.min(i + 6, length);
        line.moveTo(p.dx, p.dy);
        line.lineTo(q.dx, q.dy);
      }
    }

    if (road.isEmpty) {
      dashed(start, end);
    } else {
      dashed(start, road.first);
      line.addPolygon(road, false);
      dashed(road.last, end);
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white
      ..strokeWidth = 8;
    canvas.drawPath(line, paint);
    canvas.drawPath(
      line,
      paint
        ..color = _startColor
        ..strokeWidth = 4.5,
    );
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) =>
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.road != road;
}
