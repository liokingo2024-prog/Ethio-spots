part of 'main.dart';

/// Shared by chat directions and the Location tab. A user-picked pin stays in
/// the current view or chat, and routing is always an explicit action.
class ShopDirections extends StatefulWidget {
  final Spot shop;
  final Spot? from;
  final MapPoint? origin;
  final ValueChanged<MapPoint>? onPick;
  final bool details;

  const ShopDirections({
    super.key,
    required this.shop,
    this.from,
    this.origin,
    this.onPick,
    this.details = false,
  });

  @override
  State<ShopDirections> createState() => _ShopDirectionsState();
}

class _ShopDirectionsState extends State<ShopDirections>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => loading || picked != null || route != null;

  MapPoint? picked;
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
      resetRoute();
    }
  }

  Future<void> chooseStart() async {
    final pin = await open<MapPoint>(
      context,
      MapPickerPage(
        title: 'Starting point',
        latitude: start?.latitude ?? 9.0192,
        longitude: start?.longitude ?? 38.7525,
      ),
    );
    if (pin == null || !mounted) return;
    if (widget.from == null && widget.onPick != null) {
      widget.onPick!(pin);
    } else {
      setState(() {
        picked = pin;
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
    String letter,
    String text,
    Color color, {
    bool editable = false,
  }) {
    final row = Row(
      children: [
        CircleAvatar(
          radius: 11,
          backgroundColor: color,
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: strong.copyWith(fontSize: 12, color: Colors.white),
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
    final km = shop.hasPin ? pin?.distanceKm(shop) : null;
    final same = km != null && km < .001;
    final theme = Theme.of(context);
    String distance(double km) =>
        km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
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
            'A',
            from?.name ?? (pin == null ? 'Choose starting point' : 'Your pin'),
            _startColor,
            editable: true,
          ),
          stop('B', shop.name, pine),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: MapView(
              latitude: shop.latitude,
              longitude: shop.longitude,
              height: 228,
              zoom: 15,
              start: same ? null : pin,
              road: route?.points ?? const [],
            ),
          ),
          const SizedBox(height: 10),
          if (widget.details && pin == null)
            Text(
              '${shop.latitude.toStringAsFixed(4)}° N, ${shop.longitude.toStringAsFixed(4)}° E',
              style: strong.copyWith(fontSize: 12),
            ),
          if (pin == null)
            Text(
              from == null
                  ? 'Pick a start to see the line on the map.'
                  : 'This starting place has no pin. Choose one to preview the route.',
              style: theme.textTheme.bodySmall,
            )
          else if (same)
            const Text('Both pins are in the same place.')
          else if (route case final trip?)
            Text(
              '${distance(trip.km)} · About ${trip.minutes} min by car · OSRM',
              style: strong.copyWith(color: theme.colorScheme.primary),
            )
          else ...[
            Text('${distance(km!)} in a straight line', style: strong),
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
          const SizedBox(height: 8),
          if (from != null || pin != null)
            Text('From ${from?.name ?? "your pin"}', style: strong),
          Text(
            '${shop.name} has no map pin. Google Maps can look up the address.',
          ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => launchUri(
            context,
            googleDirections(shop, start: pin, from: from),
          ),
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: const Text('Open in Google Maps'),
        ),
      ],
    );
  }
}
