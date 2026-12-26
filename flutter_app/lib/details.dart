part of 'main.dart';

Future<void> launchUri(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri)) return;
  } on PlatformException {
    // Some devices have no handler for the selected scheme.
  }
  if (context.mounted) message(context, 'No app could open this link.');
}

String formatPhone(String phone) {
  final clean = phone.trim().replaceAll(' ', '').replaceAll('-', '');
  if (clean.length != 9) return clean;
  return '${clean.substring(0, 3)} ${clean.substring(3, 6)} ${clean.substring(6)}';
}

class Details extends StatelessWidget {
  final Directory d;
  final Spot spot;
  const Details(this.d, this.spot, {super.key});

  void _call(BuildContext context, Spot s) =>
      launchUri(context, Uri.parse('tel:+251${s.phone}'));

  void _telegram(BuildContext context, Spot s) =>
      launchUri(context, Uri.https('t.me', s.telegram));

  void _whatsapp(BuildContext context, Spot s) {
    final digits = s.whatsapp.replaceAll(RegExp(r'[^0-9]'), '');
    launchUri(context, Uri.parse('https://wa.me/$digits'));
  }

  Future<void> _talk(BuildContext context, Spot s) async {
    if (!ensureSignedIn(
      context,
      d,
      d.tr(
        'Sign in to talk to shops and services.',
        'ከሱቆችና አገልግሎቶች ጋር ለመነጋገር ይግቡ።',
        'Sookii fi tajaajilawwan waliin haasa’uuf seeni.',
      ),
    )) {
      return;
    }
    final talk = await d.openTalk(s);
    if (!context.mounted) return;
    if (talk == null) {
      message(
        context,
        d.tr(
          'Could not start the talk. Check your connection and try again.',
          'ውይይቱን መጀመር አልተቻለም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።',
          'Haasawaa jalqabuu hin danda’amne. Walitti hidhamiinsa keessan mirkaneessaa irra deebi’aa yaalaa.',
        ),
      );
      return;
    }
    open(context, TalkPage(d, talk));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) {
      final s = spot;
      final scheme = Theme.of(context).colorScheme;
      final rating = d.rating(s);
      final count = d.forSpot(s).length;
      final isOpen = openNow(s);
      final headerHeight = wideScreen(context) ? 360.0 : 250.0;
      return DefaultTabController(
        length: 3,
        child: Scaffold(
          floatingActionButton: s.owned
              ? null
              : FloatingActionButton.extended(
                  heroTag: null,
                  tooltip: d.tr(
                    'Talk to this listing',
                    'ከዚህ ዝርዝር ጋር ተነጋገር',
                    'Tarree kana waliin haasa’i',
                  ),
                  backgroundColor: pine,
                  foregroundColor: paper,
                  elevation: 5,
                  shape: const StadiumBorder(
                    side: BorderSide(color: Color(0x40ffffff)),
                  ),
                  icon: const Icon(Icons.forum_outlined, size: 22),
                  label: Text(
                    d.tr('Talk', 'ተነጋገር', 'Haasa’i'),
                    style: strong.copyWith(fontSize: 15),
                  ),
                  onPressed: () => _talk(context, s),
                ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: wideScreen(context) ? 860.0 : 720.0,
                ),
                child: NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    SliverAppBar(
                      expandedHeight: headerHeight,
                      pinned: true,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      scrolledUnderElevation: 0,
                      leading: Center(
                        child: IconButton.filled(
                          tooltip: 'Back',
                          style: IconButton.styleFrom(
                            backgroundColor: paper,
                            foregroundColor: pine,
                          ),
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      actions: [
                        IconButton.filled(
                          tooltip: 'Share',
                          style: IconButton.styleFrom(
                            backgroundColor: paper,
                            foregroundColor: pine,
                          ),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(
                                text: '${s.name} — ${s.address}. ${s.about}',
                              ),
                            );
                            if (context.mounted) {
                              message(
                                context,
                                'Copied listing summary to share',
                              );
                            }
                          },
                          icon: const Icon(Icons.ios_share_rounded, size: 20),
                        ),
                        gutter,
                        Bookmark(d, s),
                        gutter,
                      ],
                      flexibleSpace: LayoutBuilder(
                        builder: (context, constraints) {
                          final top = MediaQuery.paddingOf(context).top;
                          final progress =
                              ((headerHeight - constraints.maxHeight) /
                                      (headerHeight - kToolbarHeight - top))
                                  .clamp(0.0, 1.0)
                                  .toDouble();
                          if (progress >= 1) {
                            return const GlassSurface(
                              child: SizedBox.expand(),
                            );
                          }
                          return Opacity(
                            opacity: 1 - progress,
                            child: Transform.scale(
                              scale: 1 - progress * .06,
                              alignment: Alignment.topCenter,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  12,
                                  top + 6,
                                  12,
                                  4,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x26101a16),
                                        blurRadius: 26,
                                        offset: Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(28),
                                    child: SpotHero(s),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.category.toUpperCase(),
                                    style: label,
                                  ),
                                ),
                                if (rating > 0) ...[
                                  const Icon(Icons.star_rounded, color: gold),
                                  const SizedBox(width: 4),
                                  Text(
                                    rating.toStringAsFixed(1),
                                    style: strong,
                                  ),
                                  if (count > 0)
                                    Text(
                                      ' ($count Reviews)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ],
                            ),
                            Text(s.name, style: display(34)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.place_outlined, size: 17),
                                Expanded(
                                  child: Text(
                                    s.isService
                                        ? ' ${s.locationLabel}'
                                        : ' ${s.area}, Addis Ababa',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPersistentHeader(pinned: true, delegate: _Tabs()),
                  ],
                  body: TabBarView(
                    children: [
                      PageList([
                        if (s.isService) ...[
                          _ServiceSummary(d, s),
                          space,
                          if (s.isEmergency) ...[
                            Row(
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  size: 18,
                                  color: gold,
                                ),
                                Expanded(
                                  child: Text(
                                    d.tr(
                                      'Emergency / On-call',
                                      'አስቸኳይ / በጥሪ',
                                      'Ariifachiisaa / Waamichaan',
                                    ),
                                    style: strong,
                                  ),
                                ),
                              ],
                            ),
                            space,
                          ],
                          if (s.serviceAreas.isNotEmpty) ...[
                            Text(
                              d.tr(
                                'Service areas',
                                'የአገልግሎት አካባቢዎች',
                                'Naannoolee tajaajilaa',
                              ),
                              style: strong,
                            ),
                            Text(s.serviceAreas.join(' · ')),
                            space,
                          ],
                        ],
                        Text(
                          s.isService
                              ? d.tr(
                                  'About this service',
                                  'ስለ አገልግሎቱ',
                                  'Waa’ee tajaajilichaa',
                                )
                              : 'About this spot',
                          style: display(24),
                        ),
                        space,
                        Text(
                          s.about,
                          style: const TextStyle(fontSize: 16, height: 1.6),
                        ),
                        space,
                        if (!s.isService && s.menu.isNotEmpty)
                          Panel(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  d.tr(
                                    'Menu & fixed prices',
                                    'የዕቃዎች ዋጋ',
                                    'Tarree fi gatii murtaa’aa',
                                  ),
                                  style: display(20),
                                ),
                                for (final item in s.menu)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(item.name, style: strong),
                                        ),
                                        gutter,
                                        Text(
                                          '${formatBirr(item.price)} Birr',
                                          style: strong.copyWith(
                                            color: scheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (s.landmark.isNotEmpty)
                          Panel(
                            Row(
                              children: [
                                const Icon(
                                  Icons.signpost_outlined,
                                  color: gold,
                                ),
                                gutter,
                                Expanded(
                                  child: Text(
                                    s.landmark,
                                    style: const TextStyle(height: 1.45),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (s.phone.isNotEmpty ||
                            s.telegram.isNotEmpty ||
                            s.whatsapp.isNotEmpty) ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (s.phone.isNotEmpty)
                                ActionChip(
                                  avatar: const Icon(Icons.call_outlined),
                                  label: Text('+251 ${formatPhone(s.phone)}'),
                                  onPressed: () => _call(context, s),
                                ),
                              if (s.telegram.isNotEmpty)
                                ActionChip(
                                  label: const Text('Telegram'),
                                  onPressed: () => _telegram(context, s),
                                ),
                              if (s.whatsapp.isNotEmpty)
                                ActionChip(
                                  label: const Text('WhatsApp'),
                                  onPressed: () => _whatsapp(context, s),
                                ),
                            ],
                          ),
                          space,
                        ],
                        if (!s.isService &&
                            (s.phone.isNotEmpty ||
                                s.telegram.isNotEmpty ||
                                s.whatsapp.isNotEmpty))
                          Panel(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Connect', style: display(21)),
                                space,
                                if (s.telegram.isNotEmpty ||
                                    s.whatsapp.isNotEmpty)
                                  Row(
                                    children: [
                                      if (s.telegram.isNotEmpty)
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                            ),
                                            onPressed: () =>
                                                _telegram(context, s),
                                            icon: const Icon(
                                              Icons.send_rounded,
                                              size: 17,
                                            ),
                                            label: const Text(
                                              'Telegram',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      if (s.telegram.isNotEmpty &&
                                          s.whatsapp.isNotEmpty)
                                        const SizedBox(width: 8),
                                      if (s.whatsapp.isNotEmpty)
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                            ),
                                            onPressed: () =>
                                                _whatsapp(context, s),
                                            icon: const Icon(
                                              Icons.chat_rounded,
                                              size: 17,
                                            ),
                                            label: const Text(
                                              'WhatsApp',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                if (s.phone.isNotEmpty) ...[
                                  if (s.telegram.isNotEmpty ||
                                      s.whatsapp.isNotEmpty)
                                    const SizedBox(height: 8),
                                  FilledButton.icon(
                                    onPressed: () => _call(context, s),
                                    icon: const Icon(
                                      Icons.call_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      'Call +251 ${formatPhone(s.phone)}',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        Panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (s.isService)
                                Text(
                                  d.tr(
                                    'Call to confirm availability and pricing.',
                                    'የአገልግሎት ሰዓትና ዋጋ በስልክ ያረጋግጡ።',
                                    'Yeroo fi gatii bilbilaan mirkaneeffadhaa.',
                                  ),
                                  style: strong,
                                )
                              else ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Business hours',
                                        style: display(21),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            (isOpen
                                                    ? scheme.primary
                                                    : scheme.error)
                                                .withValues(alpha: .15),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        isOpen ? 'OPEN NOW' : 'CLOSED NOW',
                                        style: label.copyWith(
                                          fontSize: 9,
                                          letterSpacing: 1.2,
                                          color: isOpen
                                              ? scheme.primary
                                              : scheme.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                space,
                                for (int i = 0; i < 7; i++)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 5,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(child: Text(days[i])),
                                        Text(
                                          s.hours[i],
                                          style: strong.copyWith(
                                            color: s.hours[i] == 'Closed'
                                                ? scheme.error
                                                : null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                              if (s.payments.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  'Accepted payments',
                                  style: strong.copyWith(fontSize: 13),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final p in s.payments)
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(
                                          Icons.payments_outlined,
                                          size: 16,
                                        ),
                                        label: Text(
                                          p,
                                          style: strong.copyWith(fontSize: 12),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ]),
                      _ReviewSection(d: d, s: s),
                      if (s.mobileOnly)
                        PageList([
                          Panel(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.tr(
                                    'Service areas',
                                    'የአገልግሎት አካባቢዎች',
                                    'Naannoolee tajaajilaa',
                                  ),
                                  style: display(22),
                                ),
                                space,
                                Text(s.locationLabel, style: strong),
                                space,
                                Text(
                                  d.tr(
                                    'This provider comes to you. Call to arrange a visit.',
                                    'አገልግሎት ሰጪው ወደ እርስዎ ይመጣል። በስልክ ይቀጥሩ።',
                                    'Kennaan tajaajilaa gara keessan dhufa. Bilbilaa beellama qabaa.',
                                  ),
                                ),
                                space,
                                FilledButton.icon(
                                  onPressed: () => _call(context, s),
                                  icon: const Icon(Icons.call_outlined),
                                  label: Text('+251 ${formatPhone(s.phone)}'),
                                ),
                              ],
                            ),
                          ),
                        ])
                      else
                        PageList([
                          Panel(
                            ShopDirections(
                              shop: s,
                              details: true,
                              myLocation: d.myLocation,
                              onSaveMyLocation: d.setMyLocation,
                              onSetShopPin: s.owned
                                  ? (point) => d.setShopPin(s, point)
                                  : null,
                            ),
                          ),
                          Panel(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (s.serviceAreas.isNotEmpty) ...[
                                  Text(
                                    d.tr(
                                      'Service areas',
                                      'የአገልግሎት አካባቢዎች',
                                      'Naannoolee tajaajilaa',
                                    ),
                                    style: strong,
                                  ),
                                  Text(s.serviceAreas.join(' · ')),
                                  space,
                                ],
                                Text('Address details', style: display(20)),
                                const SizedBox(height: 10),
                                Text(s.area, style: strong),
                                const SizedBox(height: 4),
                                Text(
                                  s.address,
                                  style: const TextStyle(height: 1.45),
                                ),
                                space,
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Tooltip(
                                    message: 'Copy address',
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                      ),
                                      onPressed: () async {
                                        await Clipboard.setData(
                                          ClipboardData(text: s.address),
                                        );
                                        if (context.mounted) {
                                          message(context, 'Address copied');
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.copy_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Copy'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Tabs extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 56;
  @override
  bool shouldRebuild(_Tabs oldDelegate) => false;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final tabs = SizedBox(
      height: 48,
      child: Material(
        type: MaterialType.transparency,
        child: const TabBar(
          dividerColor: Colors.transparent,
          tabs: [
            Tab(text: 'Info'),
            Tab(text: 'Reviews'),
            Tab(text: 'Location'),
          ],
        ),
      ),
    );
    if (overlapsContent) {
      return GlassSurface(child: Center(child: tabs));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(20),
        child: tabs,
      ),
    );
  }
}
