part of 'main.dart';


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
  Icons.directions_transit_outlined,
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
