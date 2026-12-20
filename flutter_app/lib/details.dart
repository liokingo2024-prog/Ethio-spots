part of 'main.dart';

class Details extends StatelessWidget {
  final Directory d;
  final Spot spot;
  const Details(this.d, this.spot, {super.key});

  Future<void> launch(BuildContext context, Uri uri) async {
    try {
      if (await launchUrl(uri)) return;
    } on PlatformException {
      // Some devices have no handler for the selected scheme.
    }
    if (context.mounted) message(context, 'No app could open this link.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) {
      final s = spot;
      final rating = d.rating(s);
      final address = '${s.name}, ${s.area}, Addis Ababa, Ethiopia';
      return DefaultTabController(
        length: 3,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    SliverAppBar(
                      expandedHeight: 250,
                      pinned: true,
                      backgroundColor: Theme.of(
                        context,
                      ).scaffoldBackgroundColor,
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
                      actions: [Bookmark(d, s), gutter],
                      flexibleSpace: FlexibleSpaceBar(background: SpotImage(s)),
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
                                  Text(
                                    rating.toStringAsFixed(1),
                                    style: strong,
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
                                  child: Text(' ${s.area}, Addis Ababa'),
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
                        Text('About this spot', style: display(24)),
                        space,
                        Text(
                          s.about,
                          style: const TextStyle(fontSize: 16, height: 1.6),
                        ),
                        space,
                        Wrap(
                          spacing: 8,
                          children: [
                            if (s.phone.isNotEmpty)
                              ActionChip(
                                avatar: const Icon(Icons.call_outlined),
                                label: Text('+251 ${s.phone}'),
                                onPressed: () => launch(
                                  context,
                                  Uri.parse('tel:+251${s.phone}'),
                                ),
                              ),
                            if (s.telegram.isNotEmpty)
                              ActionChip(
                                label: const Text('Telegram'),
                                onPressed: () => launch(
                                  context,
                                  Uri.https('t.me', s.telegram),
                                ),
                              ),
                            if (s.whatsapp.isNotEmpty)
                              ActionChip(
                                label: const Text('WhatsApp'),
                                onPressed: () => launch(
                                  context,
                                  Uri.https('wa.me', s.whatsapp),
                                ),
                              ),
                          ],
                        ),
                        space,
                        Panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Business hours', style: display(21)),
                              space,
                              for (int i = 0; i < 7; i++)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(child: Text(days[i])),
                                      Text(s.hours[i], style: strong),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ]),
                      PageList([
                        FilledButton.icon(
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Write a review'),
                          onPressed: () => open(context, WriteReview(d, s)),
                        ),
                        space,
                        if (d.forSpot(s).isEmpty)
                          const Center(
                            child: Text('Be the first to review this place.'),
                          ),
                        for (final review in d.forSpot(s))
                          ReviewCard(d, review),
                      ]),
                      PageList([
                        Panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Icon(Icons.place, size: 54, color: gold),
                              space,
                              Text(
                                s.area,
                                style: display(24),
                                textAlign: TextAlign.center,
                              ),
                              space,
                              Text(address, textAlign: TextAlign.center),
                              space,
                              FilledButton.icon(
                                onPressed: () => launch(
                                  context,
                                  Uri.https('www.google.com', '/maps/dir/', {
                                    'api': '1',
                                    'destination': address,
                                  }),
                                ),
                                icon: const Icon(Icons.directions),
                                label: const Text('Directions'),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: address),
                                  );
                                  if (context.mounted) {
                                    message(context, 'Address copied');
                                  }
                                },
                                icon: const Icon(Icons.copy_rounded),
                                label: const Text('Copy address'),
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
  double get minExtent => 48;
  @override
  double get maxExtent => 48;
  @override
  bool shouldRebuild(_Tabs oldDelegate) => false;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Material(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: const TabBar(
      tabs: [
        Tab(text: 'Info'),
        Tab(text: 'Reviews'),
        Tab(text: 'Location'),
      ],
    ),
  );
}

class ReviewCard extends StatelessWidget {
  final Directory d;
  final Review review;
  final bool owner;
  const ReviewCard(this.d, this.review, {this.owner = false, super.key});
  @override
  Widget build(BuildContext context) {
    final r = review;
    return Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (owner)
            Text(
              d.spots.firstWhere((s) => s.id == r.spot).name,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          Row(
            children: [
              Expanded(child: Text(r.author, style: strong)),
              for (int i = 0; i < r.rating; i++)
                const Icon(Icons.star_rounded, size: 18, color: gold),
            ],
          ),
          const SizedBox(height: 8),
          Text(r.note, style: const TextStyle(height: 1.5)),
          if (r.reply.isNotEmpty) ...[
            space,
            const Text('Owner reply', style: strong),
            Text(r.reply),
          ],
          if (owner)
            TextButton(
              onPressed: () async {
                final text = await ask(
                  context,
                  'Reply to ${r.author}',
                  'Your reply',
                  initial: r.reply,
                );
                if (text != null) {
                  r.reply = text;
                  d.persist();
                }
              },
              child: Text(r.reply.isEmpty ? 'Reply' : 'Edit reply'),
            )
          else
            TextButton.icon(
              onPressed: () {
                r.helpful = !r.helpful;
                d.persist();
              },
              icon: Icon(
                r.helpful ? Icons.thumb_up : Icons.thumb_up_outlined,
                size: 17,
              ),
              label: Text(r.helpful ? 'Helpful (1)' : 'Helpful'),
            ),
        ],
      ),
    );
  }
}

class WriteReview extends StatefulWidget {
  final Directory d;
  final Spot s;
  const WriteReview(this.d, this.s, {super.key});
  @override
  State<WriteReview> createState() => _WriteReviewState();
}

class _WriteReviewState extends State<WriteReview> {
  int stars = 0;
  String note = '';
  late String author = widget.d.profile;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Write a review')),
    body: PageList([
      Text(widget.s.name, style: display(28)),
      space,
      const Text('Rate your visit', style: strong),
      Wrap(
        children: [
          for (int i = 1; i <= 5; i++)
            IconButton(
              tooltip: '$i stars',
              onPressed: () => setState(() => stars = i),
              icon: Icon(
                i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 32,
                color: gold,
              ),
            ),
        ],
      ),
      space,
      TextFormField(
        initialValue: author,
        decoration: const InputDecoration(labelText: 'Your name (optional)'),
        onChanged: (s) => author = s,
      ),
      space,
      TextField(
        decoration: const InputDecoration(
          labelText: 'Your experience',
          alignLabelWithHint: true,
        ),
        maxLines: 5,
        onChanged: (s) => setState(() => note = s.trim()),
      ),
      space,
      FilledButton(
        onPressed: stars == 0 || note.isEmpty
            ? null
            : () {
                widget.d.reviews.insert(
                  0,
                  Review(
                    widget.s.id,
                    author.trim().isEmpty ? 'Anonymous' : author.trim(),
                    stars,
                    note,
                  ),
                );
                widget.d.persist();
                Navigator.pop(context);
              },
        child: const Text('Post review'),
      ),
    ]),
  );
}
