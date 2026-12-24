part of 'main.dart';

class SpotImage extends StatelessWidget {
  final Spot spot;
  const SpotImage(this.spot, {super.key});
  @override
  Widget build(BuildContext context) {
    if (spot.image.isNotEmpty) {
      return listingPhoto(spot.image, fit: BoxFit.cover);
    }
    if (spot.isService) return _ServiceImage(spot.category);
    if (spot.photo < 0) {
      return Image.asset('assets/highlands.jpg', fit: BoxFit.cover);
    }
    // Select a tile from the two-by-two collection of local photos.
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, c) {
          final size = c.biggest.longestSide;
          return OverflowBox(
            maxWidth: size * 2.02,
            maxHeight: size * 2.02,
            alignment: Alignment(
              spot.photo.isEven ? -1 : 1,
              spot.photo < 2 ? -1 : 1,
            ),
            child: Image.asset(
              'assets/places.jpg',
              width: size * 2.02,
              height: size * 2.02,
              fit: BoxFit.cover,
            ),
          );
        },
      ),
    );
  }
}

const categoryIcons = [
  Icons.coffee_outlined,
  Icons.account_balance_outlined,
  Icons.park_outlined,
  Icons.restaurant_rounded,
  Icons.shopping_bag_outlined,
  Icons.hotel_outlined,
  Icons.local_pharmacy_outlined,
  Icons.hardware_outlined,
  Icons.bakery_dining,
  Icons.local_bar,
  Icons.nightlife,
  Icons.local_drink,
  Icons.lunch_dining,
  Icons.fastfood,
  Icons.local_grocery_store,
  Icons.storefront,
  Icons.set_meal,
  Icons.checkroom,
  Icons.devices,
  Icons.smartphone,
  Icons.chair,
  Icons.menu_book,
  Icons.brush,
  Icons.diamond,
  Icons.card_giftcard,
  Icons.fitness_center,
  Icons.cut,
  Icons.spa,
  Icons.local_hospital,
  Icons.medical_services,
  Icons.pets,
  Icons.account_balance_wallet,
  Icons.atm,
  Icons.currency_exchange,
  Icons.local_gas_station,
  Icons.local_car_wash,
  Icons.car_repair,
  Icons.local_parking,
  Icons.bed,
  Icons.tour,
  Icons.luggage,
  Icons.local_library,
  Icons.movie,
  Icons.event,
  Icons.business_center,
  Icons.wifi,
  Icons.pool,
  Icons.school,
  Icons.child_care,
  Icons.class_,
  Icons.church,
  Icons.mosque,
  Icons.celebration,
  Icons.photo_camera,
  Icons.print,
  Icons.local_laundry_service,
  Icons.content_cut,
  Icons.home_work,
  Icons.construction,
  Icons.gavel,
  Icons.calculate,
  Icons.verified_user,
  Icons.local_post_office,
  Icons.local_shipping,
  Icons.agriculture,
  Icons.toys,
  Icons.music_note,
  Icons.palette,
  Icons.handyman,
  Icons.emoji_food_beverage,
];

Widget menuButton(BuildContext context, Directory d) => wideScreen(context)
    ? const SizedBox.shrink()
    : IconButton.filledTonal(
        style: IconButton.styleFrom(
          backgroundColor: Theme.of(
            context,
          ).colorScheme.primary.withValues(alpha: .1),
          foregroundColor: Theme.of(context).colorScheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        tooltip: d.tr('Open menu', 'ምናሌውን ክፈት', 'Baafata bani'),
        icon: const Icon(Icons.menu_rounded),
        onPressed: () => Scaffold.of(context).openDrawer(),
      );

class Discover extends StatefulWidget {
  final Directory data;
  const Discover(this.data, {super.key});
  @override
  State<Discover> createState() => _DiscoverState();
}

class _DiscoverState extends State<Discover> {
  final search = TextEditingController();
  String category = '';
  int sort = 0;
  bool compactChat = false;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (event) {
          if (event.depth == 0 && event.metrics.axis == Axis.vertical) {
            final compact = event.metrics.extentBefore > 64;
            if (compact != compactChat) setState(() => compactChat = compact);
          }
          return false;
        },
        child: _places(context),
      );

  Widget _chatButton(BuildContext context) {
    final d = widget.data;
    final chat = d.tr('AI chat', 'AI ውይይት', 'Haasawa AI');
    return FloatingActionButton.extended(
      heroTag: null,
      tooltip: chat,
      backgroundColor: pine,
      foregroundColor: paper,
      elevation: 5,
      shape: const StadiumBorder(side: BorderSide(color: Color(0x40ffffff))),
      extendedPadding: const EdgeInsets.symmetric(horizontal: 16),
      extendedIconLabelSpacing: 0,
      icon: const _ShopIcon.assistant(size: 24),
      label: AnimatedSize(
        alignment: Alignment.centerLeft,
        curve: Curves.easeOutCubic,
        duration: const Duration(milliseconds: 200),
        child: compactChat
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: Text(chat, style: strong.copyWith(fontSize: 15)),
              ),
      ),
      onPressed: () {
        FocusScope.of(context).unfocus();
        if (!ensureSignedIn(
          context,
          d,
          d.tr(
            'Sign in to use AI chat.',
            'AI ውይይት ለመጠቀም ይግቡ።',
            'Haasawa AI fayyadamuuf seeni.',
          ),
        )) {
          return;
        }
        open(context, ShopAssistant(d, initial: search.text));
      },
    );
  }

  Widget _places(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    final query = search.text.toLowerCase().trim();
    final all = d.spots.where((s) => s.live);
    final spots = d.ai.search(query, category: category, sort: sort);
    final featured = query.isEmpty && category.isEmpty && sort == 0;
    final pick = spots.firstOrNull;
    final suggestions = query.isEmpty
        ? const <String>[]
        : searchSuggestions
              .where(
                (s) =>
                    s.toLowerCase().contains(query) &&
                    s.split(' / ').first.toLowerCase() != query,
              )
              .toList();
    final wide = wideScreen(context);
    final refresh = d.online
        ? IconButton(
            tooltip: 'Refresh listings',
            onPressed: d.refreshing ? null : d.refresh,
            icon: d.refreshing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          )
        : null;
    final heading = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        d.tr('Explore Ethiopia', 'ኢትዮጵያን ያስሱ', 'Itoophiyaa sakatta’i'),
        style: display(wide ? 42 : 38),
      ),
    );
    return PageList(width: 1040, floatingButton: _chatButton(context), [
      if (wide) ...[
        Row(
          children: [
            Expanded(child: heading),
            if (refresh != null) ...[const SizedBox(width: 12), refresh],
          ],
        ),
        space,
      ] else ...[
        Row(
          children: [
            menuButton(context, d),
            gutter,
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ethio-spots',
                  style: display(23).copyWith(color: scheme.primary),
                ),
              ),
            ),
            if (refresh != null) refresh,
          ],
        ),
        space,
        heading,
        space,
      ],
      TextField(
        controller: search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintStyle: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 14,
            fontVariations: const [FontVariation('wght', 500)],
          ),
          hintText: d.tr(
            'Try “coffee in Bole” or “open now”',
            'ቦታ፣ ምግብ፣ ቡና ይፈልጉ',
            'Bakka, nyaata, buna barbaadi',
          ),
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(search.clear),
                ),
        ),
      ),
      if (suggestions.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final s in suggestions)
              ActionChip(
                shape: const StadiumBorder(),
                side: BorderSide.none,
                backgroundColor: scheme.surface,
                avatar: const Icon(Icons.north_west_rounded, size: 15),
                label: Text(s, style: strong.copyWith(fontSize: 12)),
                onPressed: () {
                  final value = s.split(' / ').first;
                  setState(
                    () => search.value = TextEditingValue(
                      text: value,
                      selection: TextSelection.collapsed(offset: value.length),
                    ),
                  );
                },
              ),
          ],
        ),
      ],
      space,
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final name in [
              '',
              'Services',
              ...categories.where((c) => all.any((s) => s.category == c)),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                  backgroundColor: scheme.surface,
                  selectedColor: scheme.primary,
                  avatar: Icon(
                    name.isEmpty
                        ? Icons.grid_view_rounded
                        : name == 'Services'
                        ? Icons.home_repair_service_outlined
                        : categoryIcons[categories.indexOf(name)],
                    size: 17,
                    color: category == name ? scheme.onPrimary : scheme.primary,
                  ),
                  label: Text(
                    name.isEmpty
                        ? d.tr('All', 'ሁሉም', 'Hunda')
                        : name == 'Services'
                        ? d.tr('Services', 'አገልግሎቶች', 'Tajaajiloota')
                        : name,
                    style: strong.copyWith(
                      color: category == name
                          ? scheme.onPrimary
                          : scheme.onSurface,
                    ),
                  ),
                  selected: category == name,
                  onSelected: (_) => setState(() => category = name),
                ),
              ),
          ],
        ),
      ),
      space,
      if (featured && pick != null) ...[
        Reveal(child: SpotCard(d, pick, hero: true)),
        space,
      ],
      Row(
        children: [
          Expanded(
            child: Text(
              featured
                  ? d.tr(
                      'Local favorites',
                      'ተወዳጅ ቦታዎች',
                      'Bakkeewwan jaallataman',
                    )
                  : d.tr(
                      '${spots.length} results',
                      '${spots.length} ውጤቶች',
                      'Bu’aa ${spots.length}',
                    ),
              style: display(24),
            ),
          ),
          PopupMenuButton<int>(
            tooltip: 'Sort places',
            initialValue: sort,
            onSelected: (v) => setState(() => sort = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 0, child: Text('Nearest')),
              PopupMenuItem(value: 1, child: Text('Highest rated')),
              PopupMenuItem(value: 2, child: Text('Saved only')),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.swap_vert, size: 18),
                const SizedBox(width: 6),
                Text(
                  const ['Nearest', 'Top rated', 'Saved only'][sort],
                  style: strong,
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (spots.isEmpty)
        Center(
          child: Column(
            children: [
              space,
              const Icon(Icons.travel_explore, size: 50),
              space,
              Text('No listings found', style: display(22)),
              TextButton(
                onPressed: () => setState(() {
                  search.clear();
                  category = '';
                  sort = 0;
                }),
                child: const Text('Clear filters'),
              ),
            ],
          ),
        )
      else
        SpotGrid(d, spots.skip(featured ? 1 : 0)),
    ]);
  }
}

class Collection extends StatelessWidget {
  final Directory d;
  final VoidCallback explore;
  const Collection(this.d, this.explore, {super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final saved = d.spots
        .where((s) => d.saved.contains(s.id) && s.live)
        .toList();
    return PageList(width: 1040, [
      space,
      Row(
        children: [
          if (!wideScreen(context)) ...[menuButton(context, d), gutter],
          Text(
            d.tr('Saved spots', 'የተቀመጡ ቦታዎች', 'Bakkeewwan kuufaman'),
            style: label.copyWith(color: scheme.primary),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text('YOUR COLLECTION', style: display(34)),
      space,
      Row(
        children: [
          Expanded(child: Text('Archived Gems', style: display(22))),
          Text(
            '${saved.length} Spots Saved',
            style: strong.copyWith(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (saved.isEmpty)
        Panel(
          Column(
            children: [
              space,
              const Icon(Icons.bookmark_add_outlined, size: 52, color: gold),
              space,
              Text('No spots saved yet', style: display(23)),
              space,
              Text(
                d.tr(
                  'Explore Ethiopia and save your favorite places.',
                  'ኢትዮጵያን ያስሱ፣ የሚወዷቸውንም ቦታዎች ያስቀምጡ።',
                  'Itoophiyaa sakatta’i, bakkeewwan jaallattu kuusi.',
                ),
                textAlign: TextAlign.center,
              ),
              space,
              FilledButton(
                onPressed: explore,
                child: const Text('Explore Spots'),
              ),
            ],
          ),
        )
      else
        LayoutBuilder(
          builder: (context, c) {
            final n = c.maxWidth >= 760 ? 2 : 1;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final (i, s) in saved.indexed)
                  SizedBox(
                    width: (c.maxWidth - 16 * (n - 1)) / n,
                    child: Reveal(
                      step: i,
                      child: HoverLift(
                        scale: 1.015,
                        cursor: SystemMouseCursors.basic,
                        child: _SavedCard(d, s),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
    ]);
  }
}

class _SavedCard extends StatelessWidget {
  final Directory d;
  final Spot s;
  const _SavedCard(this.d, this.s);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rating = d.rating(s);
    final (action, icon) = s.isService
        ? ('View service', Icons.home_repair_service_outlined)
        : switch (s.category) {
            'Nature' => ('Book a Guide', Icons.hiking),
            'Culture' => ('View Exhibition', Icons.museum_outlined),
            _ => ('Get Directions', Icons.near_me_outlined),
          };
    void details() {
      d.view(s);
      open(context, Details(d, s));
    }

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 190,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SpotImage(s),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0x33001711),
                        Color(0xcc001711),
                      ],
                    ),
                  ),
                ),
                Positioned(top: 8, right: 8, child: Bookmark(d, s)),
                Positioned(
                  left: 16,
                  top: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      s.category.toUpperCase(),
                      style: label.copyWith(
                        color: const Color(0xff192819),
                        fontSize: 9,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.name,
                          style: display(22).copyWith(color: Colors.white),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (rating > 0) ...[
                        const Icon(Icons.star_rounded, color: gold, size: 18),
                        const SizedBox(width: 3),
                        Text(
                          rating.toStringAsFixed(1),
                          style: strong.copyWith(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${s.locationLabel} · ${s.category}',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (s.isService) _ServiceSummary(d, s),
                const SizedBox(height: 6),
                Text(
                  s.about,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(height: 1.45),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          if (action == 'Get Directions') {
                            launchUri(
                              context,
                              Uri.https('www.google.com', '/maps/dir/', {
                                'api': '1',
                                'destination': s.address,
                              }),
                            );
                          } else {
                            details();
                          }
                        },
                        icon: Icon(icon, size: 18),
                        label: Text(action, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.outlined(
                      tooltip: 'Details for ${s.name}',
                      onPressed: details,
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SpotGrid extends StatelessWidget {
  final Directory d;
  final Iterable<Spot> spots;
  const SpotGrid(this.d, this.spots, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final n = c.maxWidth >= 840
          ? 4
          : c.maxWidth >= 570
          ? 3
          : c.maxWidth >= 290
          ? 2
          : 1;
      return Wrap(
        spacing: 14,
        runSpacing: 22,
        children: [
          for (final (i, s) in spots.indexed)
            SizedBox(
              width: (c.maxWidth - 14 * (n - 1)) / n,
              child: Reveal(step: i, child: SpotCard(d, s)),
            ),
        ],
      );
    },
  );
}

class Bookmark extends StatelessWidget {
  final Directory d;
  final Spot s;
  const Bookmark(this.d, this.s, {super.key});
  @override
  Widget build(BuildContext context) {
    final saved = d.saved.contains(s.id);
    return IconButton.filled(
      tooltip: saved ? 'Unsave ${s.name}' : 'Save ${s.name}',
      style: IconButton.styleFrom(
        backgroundColor: paper,
        foregroundColor: pine,
      ),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: .55, end: 1).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(
          saved ? Icons.bookmark : Icons.bookmark_border_rounded,
          key: ValueKey(saved),
          size: 21,
        ),
      ),
      onPressed: () => d.bookmark(s),
    );
  }
}

class SpotCard extends StatefulWidget {
  final Directory d;
  final Spot s;
  final bool hero;
  const SpotCard(this.d, this.s, {this.hero = false, super.key});

  @override
  State<SpotCard> createState() => _SpotCardState();
}

class _SpotCardState extends State<SpotCard> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final s = widget.s;
    final hero = widget.hero;
    final rating = d.rating(s);
    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => hovered = true),
        onExit: (_) => setState(() => hovered = false),
        child: AnimatedScale(
          scale: hovered ? 1.02 : 1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: GestureDetector(
            onTap: () {
              d.view(s);
              open(context, Details(d, s));
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(hero ? 26 : 18),
                  child: SizedBox(
                    height: hero
                        ? MediaQuery.sizeOf(context).width > 700
                              ? 320
                              : 218
                        : 150,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedScale(
                          scale: hovered ? 1.07 : 1,
                          duration: const Duration(milliseconds: 520),
                          curve: Curves.easeOutCubic,
                          child: SpotImage(s),
                        ),
                        if (hero) ...[
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Color(0x18001711),
                                  Color(0xe6001711),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 18,
                            top: 18,
                            child: Container(
                              decoration: BoxDecoration(
                                color: gold,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              child: Text(
                                'EDITOR’S PICK',
                                style: label.copyWith(
                                  color: const Color(0xff192819),
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 18,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.name,
                                        style: display(
                                          32,
                                        ).copyWith(color: Colors.white),
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            '${s.area}   ·   ${s.category}   ·  ',
                                            style: strong.copyWith(
                                              color: Colors.white,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 17,
                                            color: gold,
                                          ),
                                          Text(
                                            rating.toStringAsFixed(1),
                                            style: strong.copyWith(
                                              color: Colors.white,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const CircleAvatar(
                                  backgroundColor: paper,
                                  foregroundColor: pine,
                                  radius: 22,
                                  child: Icon(Icons.north_east_rounded),
                                ),
                              ],
                            ),
                          ),
                        ],
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Bookmark(d, s),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!hero) ...[
                  const SizedBox(height: 10),
                  Text(
                    s.name,
                    style: strong.copyWith(fontSize: 16),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.locationLabel,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (rating > 0) ...[
                        const Icon(Icons.star_rounded, color: gold, size: 18),
                        Text(
                          rating.toStringAsFixed(1),
                          style: strong.copyWith(fontSize: 12),
                        ),
                      ] else
                        const Text('New', style: strong),
                    ],
                  ),
                ],
                if (s.isService) _ServiceSummary(d, s),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
