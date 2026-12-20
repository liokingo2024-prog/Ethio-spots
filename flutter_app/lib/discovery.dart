part of 'main.dart';

class SpotImage extends StatelessWidget {
  final Spot spot;
  const SpotImage(this.spot, {super.key});
  @override
  Widget build(BuildContext context) {
    if (spot.image.isNotEmpty) {
      return Image.memory(base64Decode(spot.image), fit: BoxFit.cover);
    }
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
];

class Discover extends StatefulWidget {
  final Directory data;
  const Discover(this.data, {super.key});
  @override
  State<Discover> createState() => _DiscoverState();
}

class _DiscoverState extends State<Discover> {
  final search = TextEditingController();
  String category = '';
  bool ranked = false;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    final query = search.text.toLowerCase().trim();
    final all = d.spots.where((s) => s.live);
    final spots = all
        .where(
          (s) =>
              (category.isEmpty || s.category == category) &&
              [
                s.name,
                s.area,
                s.category,
                s.about,
              ].join(' ').toLowerCase().contains(query),
        )
        .toList();
    if (ranked) spots.sort((a, b) => d.rating(b).compareTo(d.rating(a)));
    final featured = query.isEmpty && category.isEmpty && !ranked;
    final pick = spots.firstOrNull;
    return PageList(width: 1040, [
      Row(
        children: [
          const CircleAvatar(
            radius: 17,
            backgroundColor: pine,
            child: Icon(Icons.location_on_rounded, size: 23, color: gold),
          ),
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
          gutter,
          const Icon(Icons.near_me_outlined, size: 16),
          const SizedBox(width: 5),
          const Text('Addis Ababa', style: strong),
        ],
      ),
      const SizedBox(height: 24),
      Text(
        d.tr('Explore Addis', 'አዲስ አበባን ያስሱ', 'Finfinnee sakatta’i'),
        style: display(39),
      ),
      space,
      TextField(
        controller: search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: d.tr(
            'Search places, food, coffee…',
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
      space,
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final name in [
              '',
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
                        : categoryIcons[categories.indexOf(name)],
                    size: 17,
                    color: category == name ? scheme.onPrimary : scheme.primary,
                  ),
                  label: Text(
                    name.isEmpty ? d.tr('All', 'ሁሉም', 'Hunda') : name,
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
      if (featured && pick != null) ...[SpotCard(d, pick, hero: true), space],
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
                  : '${spots.length} places',
              style: display(24),
            ),
          ),
          TextButton.icon(
            onPressed: () => setState(() => ranked = !ranked),
            icon: const Icon(Icons.swap_vert, size: 18),
            label: Text(ranked ? 'Recommended' : 'Top rated'),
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
              Text('No places found', style: display(22)),
              TextButton(
                onPressed: () => setState(() {
                  search.clear();
                  category = '';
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
    final saved = d.spots.where((s) => d.saved.contains(s.id) && s.live);
    return PageList(width: 1040, [
      space,
      Text(
        d.tr('Saved spots', 'የተቀመጡ ቦታዎች', 'Bakkeewwan kuufaman'),
        style: display(36),
      ),
      space,
      if (saved.isEmpty)
        Panel(
          Column(
            children: [
              space,
              const Icon(Icons.bookmark_add_outlined, size: 52, color: gold),
              space,
              Text('Build your own guide', style: display(23)),
              space,
              const Text(
                'Tap the bookmark on a place to keep it here.',
                textAlign: TextAlign.center,
              ),
              space,
              FilledButton(
                onPressed: explore,
                child: const Text('Explore places'),
              ),
            ],
          ),
        )
      else
        SpotGrid(d, saved),
    ]);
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
          for (final s in spots)
            SizedBox(
              width: (c.maxWidth - 14 * (n - 1)) / n,
              child: SpotCard(d, s),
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
      icon: Icon(
        saved ? Icons.bookmark : Icons.bookmark_border_rounded,
        size: 21,
      ),
      onPressed: () => d.bookmark(s),
    );
  }
}

class SpotCard extends StatelessWidget {
  final Directory d;
  final Spot s;
  final bool hero;
  const SpotCard(this.d, this.s, {this.hero = false, super.key});
  @override
  Widget build(BuildContext context) {
    final rating = d.rating(s);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () {
          d.views[s.id] = (d.views[s.id] ?? 0) + 1;
          d.persist();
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
                    SpotImage(s),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                    Positioned(top: 6, right: 6, child: Bookmark(d, s)),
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
                      s.area,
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
          ],
        ),
      ),
    );
  }
}
