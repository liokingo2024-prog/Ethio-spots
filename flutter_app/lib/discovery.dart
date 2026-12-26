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
      // CanvasKit's mipmap sampling (the Image default, medium) drops or
      // smears scaled images, so bundled art is drawn with bilinear sampling.
      return Image.asset(
        'assets/highlands.jpg',
        fit: BoxFit.cover,
        filterQuality: FilterQuality.low,
      );
    }
    // Show one of the four photos in the bundled collage whole, so the
    // 512 px tile keeps its full resolution instead of being cropped smaller.
    final alignment = Alignment(
      spot.photo.isEven ? -1 : 1,
      spot.photo < 2 ? -1 : 1,
    );
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: ClipRect(
          child: Align(
            alignment: alignment,
            widthFactor: .5,
            heightFactor: .5,
            child: Image.asset(
              'assets/places.jpg',
              width: 1024,
              height: 1024,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.low,
            ),
          ),
        ),
      ),
    );
  }
}

class SpotHero extends StatelessWidget {
  final Spot spot;
  const SpotHero(this.spot, {super.key});
  @override
  Widget build(BuildContext context) {
    if (spot.image.isEmpty) return SpotImage(spot);
    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy = constraints.maxHeight >= 160;
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: pine),
            // A blurred copy fills the frame so the whole photo can sit inside
            // it without cropping people out of tall uploads.
            ClipRect(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
                child: Transform.scale(
                  scale: 1.35,
                  child: listingPhoto(spot.image, fit: BoxFit.cover),
                ),
              ),
            ),
            const ColoredBox(color: Color(0x3d101a16)),
            if (roomy)
              Center(child: listingPhoto(spot.image, fit: BoxFit.contain)),
          ],
        );
      },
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
  Icons.location_city_outlined,
  Icons.forest_outlined,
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
        style: display(wide ? 50 : 38),
      ),
    );
    return PageList(width: 1040, floatingButton: _chatButton(context), [
      if (wide) ...[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.tr(
                      'ADDIS ABABA · CITY GUIDE',
                      'አዲስ አበባ · የከተማ መመሪያ',
                      'FINFINNEE · QAJEELCHA MAGAALAA',
                    ),
                    style: label.copyWith(
                      color: scheme.primary.withValues(alpha: .8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  heading,
                  const SizedBox(height: 10),
                  Text(
                    d.tr(
                      'Handpicked places, tastes and stories from around the capital.',
                      'በአዲስ አበባ ዙሪያ የተመረጡ ቦታዎች፣ ጣዕሞች እና ታሪኮች።',
                      'Bakkeewwan, dhandhamoota fi seenaa Finfinnee keessaa filataman.',
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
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
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: d.dark ? .22 : .12),
              blurRadius: 28,
              spreadRadius: -10,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: TextField(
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
                  side: BorderSide(
                    color: category == name
                        ? Colors.transparent
                        : scheme.outlineVariant.withValues(alpha: .8),
                  ),
                  showCheckmark: false,
                  backgroundColor: scheme.surface,
                  selectedColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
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
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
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
                  style: display(wide ? 28 : 24),
                ),
                const SizedBox(height: 4),
                Text(
                  featured
                      ? d.tr(
                          'Places and services the community keeps coming back to.',
                          'ማህበረሰቡ ደጋግሞ የሚመለስባቸው ቦታዎች እና አገልግሎቶች።',
                          'Bakkeewwan fi tajaajiloota hawwiin itti deebi’u.',
                        )
                      : d.tr(
                          'Sorted to match your search.',
                          'እንደ ፍለጋዎ የተደረደሩ።',
                          'Barbaacha keessaniin sirreeffaman.',
                        ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          PopupMenuButton<int>(
            tooltip: 'Sort places',
            initialValue: sort,
            onSelected: (v) => setState(() => sort = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 0, child: Text('Nearest')),
              PopupMenuItem(value: 1, child: Text('Highest rated')),
              PopupMenuItem(value: 2, child: Text('Saved only')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .8),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.swap_vert_rounded,
                    size: 17,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    const ['Nearest', 'Top rated', 'Saved only'][sort],
                    style: strong.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (spots.isEmpty)
        Panel(
          Column(
            children: [
              space,
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.travel_explore_rounded,
                  size: 36,
                  color: scheme.primary,
                ),
              ),
              space,
              Text('No listings found', style: display(22)),
              const SizedBox(height: 6),
              Text(
                d.tr(
                  'Try another word or clear the filters to see everything.',
                  'ሌላ ቃል ይሞክሩ ወይም ማጣሪያዎቹን ያጽዱ።',
                  'Jecha biraa yaali yookaan filtaroota qulqulleessi.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              space,
              FilledButton.tonal(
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
      const SizedBox(height: 30),
      Container(height: 1, color: scheme.outlineVariant.withValues(alpha: .6)),
      const SizedBox(height: 16),
      Row(
        children: [
          const CircleAvatar(
            radius: 13,
            backgroundColor: pine,
            child: Icon(Icons.location_on_rounded, color: gold, size: 16),
          ),
          const SizedBox(width: 8),
          Text(
            'Ethio-spots',
            style: display(18).copyWith(color: scheme.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              d.tr(
                'The community guide to Addis Ababa.',
                'የአዲስ አበባ የማህበረሰብ መመሪያ።',
                'Qajeelcha hawaasa Finfinnee.',
              ),
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (wide)
            Text(
              '© 2026',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
        ],
      ),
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
            child: widget.hero
                ? _hero(context, d, s, rating)
                : _card(context, d, s, rating),
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, Directory d, Spot s, double rating) {
    final wideHero = MediaQuery.sizeOf(context).width >= 760;
    final categoryIndex = categories.indexOf(s.category);
    final categoryIcon = categoryIndex < 0
        ? (s.isService
              ? _serviceIcons[s.category] ?? Icons.home_repair_service_outlined
              : Icons.storefront_outlined)
        : categoryIcons[categoryIndex];
    final heroPhoto = Stack(
      fit: StackFit.expand,
      children: [
        AnimatedScale(
          scale: hovered ? 1.06 : 1,
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          child: SpotImage(s),
        ),
        Positioned(top: 12, right: 12, child: Bookmark(d, s)),
      ],
    );
    final top = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: gold,
            borderRadius: BorderRadius.circular(30),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            'EDITOR’S PICK',
            style: label.copyWith(color: const Color(0xff192819), fontSize: 10),
          ),
        ),
        SizedBox(height: wideHero ? 16 : 12),
        Text(
          s.name,
          style: display(
            wideHero ? 40 : 30,
          ).copyWith(color: Colors.white, height: 1.05),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (wideHero) ...[
          const SizedBox(height: 10),
          Text(
            s.about,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .78),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
    final meta = Wrap(
      spacing: 12,
      runSpacing: 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _HeroMeta(Icons.place_outlined, s.locationLabel),
        _HeroMeta(categoryIcon, s.category),
        _HeroMeta(
          Icons.star_rounded,
          rating > 0
              ? rating.toStringAsFixed(1)
              : d.tr('New', 'አዲስ', 'Haaraa'),
          color: gold,
        ),
      ],
    );
    final cta = Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            d.tr('View details', 'ዝርዝሩን ይመልከቱ', 'Bal’ina ilaali'),
            style: strong.copyWith(color: pine, fontSize: 13),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.arrow_forward_rounded, size: 16, color: pine),
        ],
      ),
    );
    Widget panel(Widget child) => DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff17513f), Color(0xff0b3226)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -70,
            top: -80,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: gold.withValues(alpha: .14),
              ),
            ),
          ),
          child,
        ],
      ),
    );
    final shadow = BoxShadow(
      color: const Color(0xff0c3528).withValues(alpha: .3),
      blurRadius: 38,
      spreadRadius: -12,
      offset: const Offset(0, 20),
    );
    if (!wideHero) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [shadow],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 200, child: heroPhoto),
            panel(
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    top,
                    const SizedBox(height: 12),
                    meta,
                    const SizedBox(height: 14),
                    cta,
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      height: 340,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [shadow],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 11,
            child: panel(
              Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    top,
                    Row(
                      children: [
                        Expanded(child: meta),
                        const SizedBox(width: 12),
                        cta,
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(flex: 10, child: heroPhoto),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Directory d, Spot s, double rating) {
    final scheme = Theme.of(context).colorScheme;
    final categoryIndex = categories.indexOf(s.category);
    final categoryIcon = categoryIndex < 0
        ? (s.isService
              ? _serviceIcons[s.category] ?? Icons.home_repair_service_outlined
              : Icons.storefront_outlined)
        : categoryIcons[categoryIndex];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: .45),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xff0c3528,
            ).withValues(alpha: hovered ? .18 : .08),
            blurRadius: hovered ? 30 : 18,
            spreadRadius: -8,
            offset: Offset(0, hovered ? 16 : 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 152,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedScale(
                  scale: hovered ? 1.07 : 1,
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  child: SpotImage(s),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x40001711),
                        Color(0x00001711),
                        Color(0x33001711),
                      ],
                      stops: [0, .45, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  right: 52,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: paper.withValues(alpha: .92),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(categoryIcon, size: 13, color: pine),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              s.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: strong.copyWith(
                                fontSize: 10.5,
                                color: pine,
                                letterSpacing: .3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(top: 8, right: 8, child: Bookmark(d, s)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.name,
                  style: strong.copyWith(fontSize: 15.5, height: 1.25),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        s.locationLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (rating > 0) ...[
                      const Icon(Icons.star_rounded, color: gold, size: 16),
                      const SizedBox(width: 2),
                      Text(
                        rating.toStringAsFixed(1),
                        style: strong.copyWith(fontSize: 12),
                      ),
                    ] else
                      Text(
                        d.tr('New', 'አዲስ', 'Haaraa'),
                        style: strong.copyWith(
                          fontSize: 12,
                          color: scheme.primary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (s.isService)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: _ServiceSummary(d, s),
            ),
        ],
      ),
    );
  }
}

class _HeroMeta extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _HeroMeta(this.icon, this.text, {this.color = const Color(0xccffffff)});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: color),
      const SizedBox(width: 5),
      Text(
        text,
        style: strong.copyWith(
          fontSize: 12.5,
          color: Colors.white.withValues(alpha: .92),
        ),
      ),
    ],
  );
}
