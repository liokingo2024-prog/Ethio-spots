part of 'main.dart';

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
