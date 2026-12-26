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

class _ReviewSection extends StatefulWidget {
  final Directory d;
  final Spot s;
  const _ReviewSection({required this.d, required this.s});
  @override
  State<_ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<_ReviewSection> {
  int stars = 5;
  final feedback = TextEditingController();
  String photo = '';
  bool posted = false;
  bool posting = false;
  String? approvedPublicName;

  @override
  void dispose() {
    feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final s = widget.s;
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final profileName = d.profile.trim();
        // Profile names may have been populated from an OAuth name or email.
        // Never publish one unless this reviewer chooses it for this review.
        final canUseProfileName =
            profileName.isNotEmpty && profileName.runes.length <= 120;
        final useProfileName =
            canUseProfileName && approvedPublicName == profileName;
        final publicName = useProfileName ? profileName : 'Ethio-spots member';
        final reviews = d.forSpot(s).toList();
        final avg = d.rating(s);
        int countFor(int star) => reviews.where((r) => r.rating == star).length;
        return PageList([
          Panel(
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      Text(
                        avg == 0 ? '—' : avg.toStringAsFixed(1),
                        style: display(
                          46,
                        ).copyWith(color: gold, fontWeight: FontWeight.w800),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 1; i <= 5; i++)
                            Icon(
                              i <= avg.round()
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 16,
                              color: gold,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Based on ${reviews.length} verified reviews',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      for (int star = 5; star >= 1; star--)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 12,
                                child: Text(
                                  '$star',
                                  style: strong.copyWith(fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: reviews.isEmpty
                                        ? 0
                                        : countFor(star) / reviews.length,
                                    minHeight: 8,
                                    backgroundColor: scheme.outlineVariant
                                        .withValues(alpha: .35),
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 34,
                                child: Text(
                                  reviews.isEmpty
                                      ? '0%'
                                      : '${((countFor(star) / reviews.length) * 100).round()}%',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 10,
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
              ],
            ),
          ),
          space,
          Text('Share your experience', style: display(22)),
          const SizedBox(height: 10),
          if (d.needsSignIn)
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Sign in to comment and rate', style: strong),
                  const SizedBox(height: 8),
                  const Text(
                    'Guests can read all reviews. Sign in to post your own rating and review.',
                  ),
                  space,
                  FilledButton.icon(
                    onPressed: () => open(
                      context,
                      SignInPage(
                        client: d.store!.client,
                        reason: d.tr(
                          'Sign in to post a comment or rating.',
                          'አስተያየት ወይም ደረጃ ለመስጠት ይግቡ።',
                          'Yaada ykn sadarkaa laachuuf seeni.',
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.login_rounded),
                    label: Text(d.tr('Sign in', 'ግባ', 'Seeni')),
                  ),
                ],
              ),
            )
          else
            Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Rate your visit', style: strong),
                Wrap(
                  children: [
                    for (int i = 1; i <= 5; i++)
                      IconButton(
                        tooltip: '$i stars',
                        onPressed: () => setState(() => stars = i),
                        icon: Icon(
                          i <= stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 32,
                          color: gold,
                        ),
                      ),
                  ],
                ),
                space,
                TextField(
                  controller: feedback,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'How was the food and atmosphere?',
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: 12),
                if (photo.isNotEmpty) ...[
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: listingPhoto(
                          photo,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: IconButton.filled(
                          tooltip: 'Remove photo',
                          style: IconButton.styleFrom(
                            backgroundColor: paper,
                            foregroundColor: pine,
                          ),
                          onPressed: () => setState(() => photo = ''),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await choosePhoto(context, d, photo);
                      if (picked != null && mounted) {
                        setState(() => photo = picked);
                      }
                    },
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      photo.isEmpty
                          ? 'Add a photo (optional)'
                          : 'Change photo',
                    ),
                  ),
                ),
                if (posted) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: scheme.primary,
                          size: 20,
                        ),
                        gutter,
                        Expanded(
                          child: Text(
                            'Review posted successfully! Thank you.',
                            style: strong.copyWith(
                              fontSize: 13,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                space,
                Text(
                  d.tr(
                    'Posting publicly as: $publicName',
                    'በይፋ የሚታየው ስም፦ $publicName',
                    'Maqaa ifatti mul’atu: $publicName',
                  ),
                  style: strong,
                  key: const ValueKey('reviewPublicByline'),
                ),
                if (canUseProfileName)
                  CheckboxListTile(
                    key: const ValueKey('reviewUseProfileName'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      d.tr(
                        'Use my profile name publicly',
                        'የመገለጫ ስሜን በይፋ አሳይ',
                        'Maqaa piroofaayilii koo ifatti agarsiisi',
                      ),
                    ),
                    subtitle: Text(profileName),
                    value: useProfileName,
                    onChanged: posting
                        ? null
                        : (value) => setState(() {
                            approvedPublicName = value == true
                                ? profileName
                                : null;
                          }),
                  ),
                FilledButton(
                  onPressed: posting || feedback.text.trim().isEmpty
                      ? null
                      : () async {
                          setState(() => posting = true);
                          final ok = await d.addReview(
                            s.id,
                            stars,
                            feedback.text.trim(),
                            publicName,
                            photo: photo,
                          );
                          if (!mounted) return;
                          setState(() => posting = false);
                          if (!ok) return;
                          feedback.clear();
                          setState(() {
                            photo = '';
                            approvedPublicName = null;
                            posted = true;
                          });
                        },
                  child: const Text('Post review'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('All Reviews', style: display(22))),
              Text(
                'Sort by: Newest',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: Text('Be the first to review this place.')),
            ),
          for (final r in reviews) _ReviewTile(d, r),
          if (reviews.isNotEmpty)
            OutlinedButton(
              onPressed: () => message(
                context,
                d.online
                    ? 'You are viewing all reviews for this listing.'
                    : 'You are viewing all reviews saved on this device.',
              ),
              child: Text('View All ${reviews.length} Reviews'),
            ),
        ]);
      },
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Directory d;
  final Review r;
  const _ReviewTile(this.d, this.r);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final author = r.author.trim();
    final initials = author.isEmpty
        ? '?'
        : author
              .split(RegExp(r'\s+'))
              .map((w) => w[0])
              .take(2)
              .join()
              .toUpperCase();
    final helpful = r.helpfulCount + (r.helpful ? 1 : 0);
    return Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: scheme.primary.withValues(alpha: .18),
                foregroundColor: scheme.primary,
                child: Text(initials, style: strong.copyWith(fontSize: 12)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.author, style: strong),
                    Text(
                      timeAgo(r.at),
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < 5; i++)
                    Icon(
                      i < r.rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 15,
                      color: gold,
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            r.note,
            style: const TextStyle(
              height: 1.5,
              fontVariations: [FontVariation('wght', 500)],
            ),
          ),
          if (r.photo.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: listingPhoto(
                r.photo,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          if (r.reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Owner reply',
                    style: strong.copyWith(fontSize: 12, color: scheme.primary),
                  ),
                  const SizedBox(height: 4),
                  Text(r.reply),
                ],
              ),
            ),
          ],
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () {
              d.helpful(r);
            },
            icon: Icon(
              r.helpful ? Icons.thumb_up : Icons.thumb_up_outlined,
              size: 16,
            ),
            label: Text('Helpful ($helpful)'),
          ),
        ],
      ),
    );
  }
}

class ReviewCard extends StatelessWidget {
  final Directory d;
  final Review review;
  final bool owner;
  const ReviewCard(this.d, this.review, {this.owner = false, super.key});
  @override
  Widget build(BuildContext context) {
    final r = review;
    final scheme = Theme.of(context).colorScheme;
    final spot = d.spots.where((s) => s.id == r.spot).firstOrNull;
    return Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (owner && spot != null) ...[
            Text(
              spot.name,
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Row(
            children: [
              Expanded(child: Text(r.author, style: strong)),
              for (int i = 0; i < r.rating; i++)
                const Icon(Icons.star_rounded, size: 18, color: gold),
            ],
          ),
          if (r.at > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                timeAgo(r.at),
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            r.note,
            style: const TextStyle(
              height: 1.5,
              fontVariations: [FontVariation('wght', 500)],
            ),
          ),
          if (r.photo.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: listingPhoto(
                r.photo,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          if (r.reply.isNotEmpty) ...[
            space,
            Text(
              d.tr('Owner reply', 'የባለቤቱ መልስ', 'Deebii abbaa suuqii'),
              style: strong,
            ),
            Text(r.reply),
          ],
          if (owner)
            TextButton(
              onPressed: () async {
                final text = await ask(
                  context,
                  d,
                  d.tr(
                    'Reply to ${r.author}',
                    'ለ${r.author} መልስ ይስጡ',
                    '${r.author}f deebisi',
                  ),
                  d.tr('Your reply', 'መልስዎ', 'Deebii keessan'),
                  initial: r.reply,
                );
                if (text != null) {
                  d.reply(r, text);
                }
              },
              child: Text(
                r.reply.isEmpty
                    ? d.tr('Reply', 'መልስ ስጥ', 'Deebisi')
                    : d.tr('Edit reply', 'መልስ አርትዕ', 'Deebii gulaali'),
                style: strong,
              ),
            )
          else
            TextButton.icon(
              onPressed: () {
                d.helpful(r);
              },
              icon: Icon(
                r.helpful ? Icons.thumb_up : Icons.thumb_up_outlined,
                size: 17,
              ),
              label: Text(
                r.helpful
                    ? 'Helpful (${r.helpfulCount + 1})'
                    : 'Helpful (${r.helpfulCount})',
              ),
            ),
        ],
      ),
    );
  }
}
