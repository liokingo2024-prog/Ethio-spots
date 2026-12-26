part of 'main.dart';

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
