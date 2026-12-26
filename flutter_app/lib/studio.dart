part of 'main.dart';

// Draw the two shop symbols directly so they also work with cached web icon fonts.
class _ShopIcon extends StatelessWidget {
  final bool chart;
  final Color color;
  final double size;

  const _ShopIcon.activity({this.color = gold, this.size = 25}) : chart = true;
  const _ShopIcon.assistant({this.color = gold, this.size = 25})
    : chart = false;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ShopSymbol(chart, color));
}

class _ShopSymbol extends CustomPainter {
  final bool chart;
  final Color color;
  const _ShopSymbol(this.chart, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()..color = color;
    if (chart) {
      for (final (x, top) in const [(2.0, 12.0), (9.5, 7.0), (17.0, 2.0)]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(x, top, x + 5, 22),
            const Radius.circular(1.8),
          ),
          paint,
        );
      }
      return;
    }

    void star(double x, double y, double radius) {
      final r = radius * .25;
      canvas.drawPath(
        Path()
          ..moveTo(x, y - radius)
          ..quadraticBezierTo(x + r, y - r, x + radius, y)
          ..quadraticBezierTo(x + r, y + r, x, y + radius)
          ..quadraticBezierTo(x - r, y + r, x - radius, y)
          ..quadraticBezierTo(x - r, y - r, x, y - radius)
          ..close(),
        paint,
      );
    }

    star(9.5, 13, 9.5);
    star(19, 5, 5);
    star(20.5, 19.5, 3.5);
  }

  @override
  bool shouldRepaint(_ShopSymbol old) =>
      old.chart != chart || old.color != color;
}

class MyListings extends StatefulWidget {
  final Directory d;
  const MyListings(this.d, {super.key});

  @override
  State<MyListings> createState() => _MyListingsState();
}

enum _Visibility { all, visible, hidden, missingPin }

class _MyListingsState extends State<MyListings> {
  final search = TextEditingController();
  var filter = _Visibility.all;
  Directory get d => widget.d;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void reset() {
    search.clear();
    setState(() => filter = _Visibility.all);
  }

  Future<void> edit([Spot? shop]) async {
    if (!ensureSignedIn(
      context,
      d,
      d.tr(
        'Sign in to create and manage listings.',
        'ዝርዝር ለመፍጠርና ለማስተዳደር ይግቡ።',
        'Tarree uumuufi bulchuuf seeni.',
      ),
    )) {
      return;
    }
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final result = await open<Spot>(context, Editor(d, spot: shop));
    if (result != null && mounted) reset();
  }

  Widget shortcut(
    String name,
    Widget icon,
    VoidCallback action, {
    int count = 0,
  }) => Expanded(
    child: InkWell(
      onTap: action,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 4),
        child: Column(
          children: [
            Badge.count(
              count: count,
              isLabelVisible: count > 0,
              backgroundColor: paper,
              textColor: pine,
              textStyle: strong.copyWith(fontSize: 11),
              child: icon,
            ),
            const SizedBox(height: 7),
            Text(
              name,
              textAlign: TextAlign.center,
              style: strong.copyWith(color: paper, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (d.needsSignIn) {
      return PageList([
        const SizedBox(height: 8),
        Text(t(d, 'myListings'), style: display(27)),
        space,
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.storefront_outlined, size: 48, color: gold),
              space,
              Text(
                d.tr(
                  'Sign in to add and manage your listings. You can browse shops and services without an account.',
                  'ዝርዝሮችን ለመጨመርና ለማስተዳደር ይግቡ። ያለ መለያ ሱቆችን መመልከት ይችላሉ።',
                  'Galmeewwan kee dabaliifi bulchuuf seeni. Galmeewwan malee akkaataa ilaaluu ni dandeessu.',
                ),
                textAlign: TextAlign.center,
              ),
              space,
              FilledButton.icon(
                onPressed: () => open(
                  context,
                  SignInPage(
                    client: d.store!.client,
                    reason: d.tr(
                      'Sign in to create and manage listings.',
                      'ዝርዝር ለመፍጠርና ለማስተዳደር ይግቡ።',
                      'Tarree uumuufi bulchuuf seeni.',
                    ),
                  ),
                ),
                icon: const Icon(Icons.login_rounded),
                label: Text(d.tr('Sign in', 'ግባ', 'Seeni')),
              ),
            ],
          ),
        ),
      ]);
    }
    // Locally created shops have timestamp IDs. Show the newest above the examples.
    final created = <Spot>[];
    final examples = <Spot>[];
    for (final shop in d.shops) {
      (int.tryParse(shop.id) == null ? examples : created).add(shop);
    }
    final shops = [...created.reversed, ...examples];
    final query = search.text.trim().toLowerCase();
    final results = shops.where((s) {
      final terms = [
        s.name,
        s.area,
        s.category,
        ...s.serviceAreas,
        if (s.isService) 'service',
      ];
      if (query.isNotEmpty &&
          !terms.any((v) => v.toLowerCase().contains(query))) {
        return false;
      }
      return switch (filter) {
        _Visibility.all => true,
        _Visibility.visible => s.live,
        _Visibility.hidden => !s.live,
        _Visibility.missingPin => !s.mobileOnly && !s.hasPin,
      };
    }).toList();
    final filters = {
      _Visibility.all: t(d, 'allListings'),
      _Visibility.visible: d.tr('Visible', 'የሚታዩ', 'Kan mul’atan'),
      _Visibility.hidden: d.tr('Hidden', 'የተደበቁ', 'Kan dhokatan'),
      _Visibility.missingPin: d.tr(
        'Missing map pin',
        'ካርታ ላይ ያልተለዩ',
        'Bakka kaartaa hin qabne',
      ),
    };
    final unanswered = d.inbox.where((r) => r.reply.isEmpty).length;
    const divider = SizedBox(
      height: 36,
      child: VerticalDivider(width: 1, color: Colors.white24),
    );
    return PageList([
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(t(d, 'myListings'), style: display(27)),
            ),
          ),
          gutter,
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .45,
            ),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: () => edit(),
              icon: const Icon(Icons.add, size: 20),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(t(d, 'addListing')),
              ),
            ),
          ),
        ],
      ),
      space,
      Material(
        color: pine,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            shortcut(
              t(d, 'reviews'),
              const Icon(Icons.forum_outlined, color: gold, size: 25),
              () => open(context, Inbox(d)),
              count: unanswered,
            ),
            divider,
            shortcut(
              t(d, 'activity'),
              const _ShopIcon.activity(),
              () => open(context, ShopActivity(d)),
            ),
            divider,
            shortcut(
              t(d, 'shopAssistant'),
              const _ShopIcon.assistant(),
              () => open(context, ShopAssistant(d, owner: true)),
            ),
          ],
        ),
      ),
      space,
      if (shops.isEmpty)
        Panel(
          Column(
            children: [
              const Icon(Icons.storefront_outlined, size: 42, color: gold),
              space,
              Text(
                d.tr(
                  'Add your first listing to get started.',
                  'ለመጀመር የመጀመሪያ መዝገብዎን ያክሉ።',
                  'Jalqabuuf galmee keessan isa jalqabaa dabalaa.',
                ),
                style: strong,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        )
      else ...[
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: d.tr(
              'Search by name or area',
              'በስም ወይም በአካባቢ ይፈልጉ',
              'Maqaa ykn naannoodhaan barbaadi',
            ),
            hintStyle: TextStyle(
              fontVariations: const [FontVariation('wght', 500)],
              color: scheme.onSurfaceVariant,
              fontSize: 14,
            ),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: d.tr(
                      'Clear search',
                      'ፍለጋውን አጽዳ',
                      'Barbaacha haqi',
                    ),
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(search.clear),
                  ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                '${filters[filter]} (${results.length})',
                style: strong.copyWith(fontSize: 15),
              ),
            ),
            PopupMenuButton<_Visibility>(
              tooltip: d.tr('Filter listings', 'ሱቆችን አጣራ', 'Suuqota calali'),
              initialValue: filter,
              icon: Icon(Icons.tune_rounded, color: scheme.primary),
              onSelected: (value) => setState(() => filter = value),
              itemBuilder: (_) => [
                for (final entry in filters.entries)
                  CheckedPopupMenuItem(
                    value: entry.key,
                    checked: filter == entry.key,
                    child: Text(entry.value),
                  ),
              ],
            ),
          ],
        ),
        if (results.isEmpty)
          Panel(
            Column(
              children: [
                Text(
                  d.tr(
                    'No matching listings',
                    'የሚዛመድ ሱቅ የለም',
                    'Suuqiin walsimu hin jiru',
                  ),
                  style: strong,
                ),
                TextButton(
                  onPressed: reset,
                  child: Text(
                    d.tr(
                      'Show all listings',
                      'ሁሉንም ሱቆች አሳይ',
                      'Galmeewwan hunda agarsiisi',
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final shop in results)
          _ShopCard(d, shop, onEdit: () => edit(shop), key: ValueKey(shop.id)),
      ],
    ]);
  }
}

class _ShopCard extends StatelessWidget {
  final Directory d;
  final Spot shop;
  final VoidCallback onEdit;
  const _ShopCard(this.d, this.shop, {required this.onEdit, super.key});

  Future<void> delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(d.tr('Delete listing?', 'ሱቁ ይሰረዝ?', 'Suuqii haquu?')),
        content: Text(
          d.tr(
            d.online
                ? 'Delete ${shop.name} and its reviews for everyone? This cannot be undone.'
                : 'Remove ${shop.name} and all its reviews from this device? This cannot be undone.',
            '${shop.name} እና ሁሉም አስተያየቶቹ ከዚህ መሣሪያ ይሰረዙ? መልሶ ማግኘት አይቻልም።',
            '${shop.name} fi yaadawwan isaa hunda meeshaa kana irraa haquu? Deebisuu hin dandeessan.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t(d, 'cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(d.tr('Delete', 'ሰርዝ', 'Haqi')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final photos = [
      shop.image,
      for (final review in d.forSpot(shop)) review.photo,
    ];
    if (!await d.deleteShop(shop)) return;
    for (final photo in photos) {
      await discardPhoto(d, photo);
    }
  }

  Future<void> setPin(BuildContext context) async {
    final center = shop.pin ?? MapPoint.cityCenter;
    final point = await open<MapPoint>(
      context,
      MapPickerPage(
        title: t(d, 'shopLocation'),
        latitude: center.latitude,
        longitude: center.longitude,
      ),
    );
    if (point != null) d.setShopPin(shop, point);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final actions = [
      (
        Icon(Icons.visibility_outlined, color: scheme.primary, size: 20),
        d.tr('Preview listing', 'የመዝገቡን ገጽ ይመልከቱ', 'Fuula galmee ilaali'),
        () => open(context, Details(d, shop)),
      ),
      (
        Icon(Icons.forum_outlined, color: scheme.primary, size: 20),
        t(d, 'reviews'),
        () => open(context, Inbox(d, shop: shop)),
      ),
      if (!shop.mobileOnly)
        (
          Icon(Icons.pin_drop_outlined, color: scheme.primary, size: 20),
          shop.hasPin
              ? d.tr(
                  'Move map pin',
                  'የካርታ ምልክት አንቀሳቅስ',
                  'Mallattoo kaartaa sochoosi',
                )
              : d.tr(
                  'Add map pin',
                  'የካርታ ምልክት ጨምር',
                  'Mallattoo kaartaa dabali',
                ),
          () => setPin(context),
        ),
      (
        _ShopIcon.assistant(color: scheme.primary, size: 20),
        t(d, 'shopAssistant'),
        () => open(context, ShopAssistant(d, owner: true, spot: shop)),
      ),
      (
        Icon(Icons.delete_outline, color: scheme.error, size: 20),
        d.tr('Delete listing', 'መዝገብ ሰርዝ', 'Galmee haqi'),
        () => delete(context),
      ),
    ];
    void toggle(bool value) {
      d.visibility(shop, value);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 4),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox.square(dimension: 60, child: SpotImage(shop)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shop.name, style: strong.copyWith(fontSize: 16)),
                    if (shop.isService) _ServiceSummary(d, shop),
                    const SizedBox(height: 4),
                    Text(
                      shop.locationLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: d.tr(
                  'Manage ${shop.name}',
                  '${shop.name} ያስተዳድሩ',
                  '${shop.name} bulchi',
                ),
                icon: const Icon(Icons.more_horiz),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  for (final (icon, title, action) in actions)
                    PopupMenuItem(
                      value: action,
                      child: Row(
                        children: [
                          icon,
                          gutter,
                          Flexible(child: Text(title)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            endIndent: 8,
            color: scheme.outlineVariant.withValues(alpha: .5),
          ),
          Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: InkWell(
                    onTap: () => toggle(!shop.live),
                    child: Row(
                      children: [
                        Switch(value: shop.live, onChanged: toggle),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            shop.live
                                ? d.tr(
                                    'Visible in Explore',
                                    'በፍለጋ ላይ ይታያል',
                                    'Sakatta’i keessatti mul’ata',
                                  )
                                : d.tr('Hidden', 'የተደበቀ', 'Dhokateera'),
                            style: strong.copyWith(
                              fontSize: 12,
                              color: shop.live
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: Text(d.tr('Edit', 'አርትዕ', 'Gulaali'), style: strong),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
