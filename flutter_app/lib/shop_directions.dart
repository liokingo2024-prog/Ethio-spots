part of 'main.dart';

/// Shared by chat directions and the Location tab. A user-picked pin stays in
/// the current view or chat, and routing is always an explicit action.
class ShopDirections extends StatefulWidget {
  final Spot shop;
  final Spot? from;
  final MapPoint? origin;
  final ValueChanged<MapPoint>? onPick;
  final bool details;
  final ValueChanged<MapPoint>? onSetShopPin;
  final MapPoint? myLocation;
  final ValueChanged<MapPoint>? onSaveMyLocation;

  const ShopDirections({
    super.key,
    required this.shop,
    this.from,
    this.origin,
    this.onPick,
    this.details = false,
    this.onSetShopPin,
    this.myLocation,
    this.onSaveMyLocation,
  });

  @override
  State<ShopDirections> createState() => _ShopDirectionsState();
}

class _ShopDirectionsState extends State<ShopDirections>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive =>
      fullScreen.isShowing || loading || picked != null || route != null;

  final fullScreen = OverlayPortalController();
  final mapKey = GlobalKey();
  LocalHistoryEntry? history;

  // Use the same map and route state in both sizes. System back dismisses
  // the full screen map before leaving the chat or shop page.
  void toggleFullScreen() {
    if (fullScreen.isShowing) {
      history?.remove();
      return;
    }
    history = LocalHistoryEntry(
      onRemove: () {
        if (history == null) return;
        history = null;
        setState(fullScreen.hide);
        updateKeepAlive();
      },
    );
    ModalRoute.of(context)!.addLocalHistoryEntry(history!);
    setState(fullScreen.show);
    updateKeepAlive();
  }

  @override
  void dispose() {
    final entry = history;
    history = null;
    entry?.remove();
    super.dispose();
  }

  MapPoint? picked;
  bool usingDevice = false;
  bool usingSaved = false;
  double? locatedAccuracy;
  DrivingRoute? route;
  bool loading = false, failed = false;
  int request = 0;
  MapPoint? get start =>
      picked ?? (widget.from == null ? widget.origin : widget.from!.pin);

  void resetRoute() {
    request++;
    route = null;
    loading = failed = false;
    updateKeepAlive();
  }

  @override
  void didUpdateWidget(ShopDirections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shop != widget.shop ||
        oldWidget.from != widget.from ||
        (widget.from == null && oldWidget.origin != widget.origin)) {
      picked = null;
      usingDevice = false;
      usingSaved = false;
      locatedAccuracy = null;
      resetRoute();
    }
  }

  Future<void> setShopPin() async {
    final center = start ?? MapPoint.cityCenter;
    final pin = await open<MapPoint>(
      context,
      MapPickerPage(
        latitude: center.latitude,
        longitude: center.longitude,
        myLocation: widget.myLocation,
      ),
    );
    if (mounted && pin != null) widget.onSetShopPin?.call(pin);
  }

  Future<void> chooseStart({bool forRoute = false}) async {
    final pin = await open<MapPoint>(
      context,
      MapPickerPage(
        title: 'Starting point',
        forRoute: forRoute,
        latitude: start?.latitude ?? 9.0192,
        longitude: start?.longitude ?? 38.7525,
        myLocation: widget.myLocation,
      ),
    );
    if (pin == null || !mounted) return;
    usingDevice = false;
    usingSaved = false;
    locatedAccuracy = null;
    if (widget.from == null && widget.onPick != null) {
      picked = null;
      widget.onPick!(pin);
      // The parent chat supplies its updated starting point on rebuild.
      await WidgetsBinding.instance.endOfFrame;
    } else {
      setState(() {
        picked = pin;
        resetRoute();
      });
    }
    if (forRoute &&
        mounted &&
        start != null &&
        start!.distanceKm(widget.shop) >= .001) {
      await drive();
    }
  }

  void located(MapPoint point, double accuracy) {
    final saved = widget.myLocation;
    setState(() {
      picked = point;
      usingDevice = true;
      locatedAccuracy = accuracy;
      usingSaved =
          saved != null &&
          saved.latitude == point.latitude &&
          saved.longitude == point.longitude;
      resetRoute();
    });
  }

  Future<void> pickMyLocation({String? note}) async {
    final center = picked ?? widget.myLocation ?? start ?? MapPoint.cityCenter;
    final pin = await open<MapPoint>(
      context,
      MapPickerPage(
        title: 'Your location',
        latitude: center.latitude,
        longitude: center.longitude,
        zoom: 11,
        myLocation: widget.myLocation,
        note: note,
      ),
    );
    if (pin == null || !mounted) return;
    widget.onSaveMyLocation?.call(pin);
    usingDevice = false;
    usingSaved = false;
    locatedAccuracy = null;
    if (widget.from == null && widget.onPick != null) {
      picked = null;
      widget.onPick!(pin);
      // The parent chat supplies its updated starting point on rebuild.
      await WidgetsBinding.instance.endOfFrame;
    } else {
      setState(() {
        picked = pin;
        usingDevice = true;
        usingSaved = widget.onSaveMyLocation != null;
        locatedAccuracy = 0;
        resetRoute();
      });
    }
  }

  Future<void> drive() async {
    if (loading) return;
    final id = ++request;
    setState(() {
      loading = true;
      failed = false;
      updateKeepAlive();
    });
    final result = await DrivingRoute.fetch(start!, widget.shop.pin!);
    if (!mounted || id != request) return;
    setState(() {
      loading = false;
      route = result;
      failed = result == null;
      updateKeepAlive();
    });
  }

  Widget stop(
    String tag,
    String text,
    Color color, {
    bool editable = false,
  }) {
    final row = Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            tag,
            textScaler: TextScaler.noScaling,
            style: strong.copyWith(fontSize: 11, color: Colors.white, height: 1),
          ),
        ),
        gutter,
        Expanded(child: Text(text, style: strong.copyWith(fontSize: 14))),
        if (editable) const Icon(Icons.edit_outlined, size: 17),
      ],
    );
    if (!editable) return row;
    return TextButton(
      onPressed: chooseStart,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      child: row,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final shop = widget.shop;
    final from = picked == null ? widget.from : null;
    final pin = start;
    final mapCenter = shop.pin ?? pin ?? MapPoint.cityCenter;
    final km = shop.hasPin ? pin?.distanceKm(shop) : null;
    final same = km != null && km < .001;
    final coarse = usingDevice && (locatedAccuracy ?? 0) > 1000;
    final fixLabel = coarse ? accuracyLabel(locatedAccuracy!) : '';
    final theme = Theme.of(context);
    String distance(double km) =>
        km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
    void googleMaps() =>
        launchUri(context, googleDirections(shop, start: pin, from: from));
    final trip = route;
    final summary = trip != null
        ? '${distance(trip.km)} · About ${trip.minutes} min by car · OSRM'
        : same
        ? 'Both pins are in the same place.'
        : km == null
        ? 'Choose a starting point'
        : '${distance(km)} in a straight line';

    Widget map(bool expanded) => MapView(
      key: mapKey,
      latitude: mapCenter.latitude,
      longitude: mapCenter.longitude,
      height: expanded ? double.infinity : 264,
      zoom: shop.hasPin || pin != null ? 15 : 11,
      showPin: shop.hasPin,
      personalPin: !shop.hasPin && pin != null,
      myLocation: widget.myLocation,
      onMyLocation: located,
      onCoarseLocation: (point, accuracy) => pickMyLocation(
        note:
            'Your browser only knows your location within '
            '${accuracyLabel(accuracy)}. Pick your spot on the map and it '
            'will be saved as your location.',
      ),
      start: !shop.hasPin || same ? null : pin,
      road: trip?.points ?? const [],
      destinationLabel: shop.name,
      fullScreen: expanded,
      onToggleFullScreen: toggleFullScreen,
      routeButton: !shop.hasPin
          ? widget.onSetShopPin == null
                ? null
                : FilledButton.icon(
                    onPressed: setShopPin,
                    icon: const Icon(Icons.add_location_alt_outlined, size: 19),
                    label: const Text('Set shop pin'),
                  )
          : FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: pine,
                foregroundColor: Colors.white,
                disabledBackgroundColor: pine,
                disabledForegroundColor: Colors.white,
                elevation: 3,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 13),
              ),
              icon: loading
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.route_rounded, size: 19),
              label: Text(
                loading
                    ? 'Finding…'
                    : trip != null
                    ? 'Change start'
                    : failed
                    ? 'Retry route'
                    : 'Show route',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: loading
                  ? null
                  : pin == null || same || trip != null
                  ? () => chooseStart(forRoute: true)
                  : drive,
            ),
    );

    Widget expandedMap(BuildContext context) => Positioned.fill(
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): toggleFullScreen,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            // The app's Scaffold default is transparent, which would let the
            // page underneath show through this full screen overlay.
            backgroundColor: theme.colorScheme.surface,
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(child: map(true)),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(
                      shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: strong,
                    ),
                    subtitle: Text(
                      !shop.hasPin
                          ? (pin == null
                                ? 'Addis Ababa overview · Shop pin missing'
                                : 'Starting point only · Shop pin missing')
                          : failed
                          ? 'Driving route unavailable. $summary'
                          : trip == null && pin != null && !same
                          ? '$summary\nRouting shares both pins with OSRM.'
                          : summary,
                    ),
                    onTap: chooseStart,
                    leading: IconButton(
                      tooltip: 'Change starting point',
                      onPressed: chooseStart,
                      icon: const Icon(Icons.edit_location_alt_outlined),
                    ),
                    trailing: IconButton(
                      tooltip: 'Open in Google Maps',
                      onPressed: googleMaps,
                      icon: const Icon(Icons.open_in_new_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.details) const Divider(height: 24),
        Text(
          widget.details
              ? 'Location & Directions'
              : 'Directions to ${shop.name}',
          style: display(widget.details ? 22 : 19),
        ),
        if (shop.hasPin) ...[
          stop(
            'You',
            usingDevice
                ? (coarse ? 'My location · $fixLabel' : 'My location')
                : from?.name ??
                      (pin == null ? 'Choose starting point' : 'Your pin'),
            _startColor,
            editable: true,
          ),
          stop('Place', shop.name, pine),
          const SizedBox(height: 12),
        ] else ...[
          const SizedBox(height: 8),
          Text(
            pin == null
                ? 'Addis Ababa overview'
                : usingDevice
                ? (coarse
                      ? 'You · My location · $fixLabel'
                      : 'You · My location')
                : 'You · Starting point',
            style: strong,
          ),
          const SizedBox(height: 8),
        ],
        OverlayPortal(
          controller: fullScreen,
          overlayChildBuilder: expandedMap,
          child: fullScreen.isShowing
              ? const SizedBox(height: 264)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: map(false),
                ),
        ),
        const SizedBox(height: 10),
        if (usingSaved && widget.myLocation != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Using your saved location.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              TextButton(
                onPressed: pickMyLocation,
                child: const Text('Change'),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        if (coarse) ...[
          Text(
            'Approximate location (within $fixLabel). Without GPS your browser '
            'estimates from Wi-Fi or your network, which can land far away. '
            'Change the starting point to pick your exact spot on the map.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
        ],
        if (shop.hasPin) ...[
          if (widget.details && pin == null)
            Text(shop.pin!.label, style: strong.copyWith(fontSize: 12)),
          if (pin == null)
            Text(
              from == null
                  ? 'Pick a start to see the line on the map.'
                  : 'This starting place has no pin. Choose one to preview the route.',
              style: theme.textTheme.bodySmall,
            )
          else if (same || trip != null)
            Text(
              summary,
              style: strong.copyWith(color: theme.colorScheme.primary),
            )
          else ...[
            Text(summary, style: strong),
            if (failed)
              Text(
                'Driving route unavailable. The dashed line shows the direct distance.',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: loading ? null : drive,
              icon: loading
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.directions_car_outlined, size: 19),
              label: Text(
                loading
                    ? 'Finding route…'
                    : failed
                    ? 'Retry driving route'
                    : 'Show driving route',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Shares both pins with OSRM for routing.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ] else ...[
          Text(
            'The shop’s exact location is missing. Google Maps can look up its address.',
          ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: googleMaps,
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: const Text('Open in Google Maps'),
        ),
      ],
    );
  }
}
