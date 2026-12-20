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
  if (clean.length != 9) return clean.isEmpty ? '911 234 567' : clean;
  return '${clean.substring(0, 3)} ${clean.substring(3, 6)} ${clean.substring(6)}';
}

bool openNow(Spot s) {
  final today = s.hours[DateTime.now().weekday - 1];
  if (today == 'Closed' || !today.contains('–')) return false;
  final parts = today.split('–');
  if (parts.length != 2) return false;
  int minutes(String value) {
    final p = value.split(':').map(int.tryParse).toList();
    if (p.length != 2 || p[0] == null || p[1] == null) return -1;
    return p[0]! * 60 + p[1]!;
  }

  final from = minutes(parts[0]);
  final to = minutes(parts[1]);
  if (from < 0 || to < 0) return false;
  final now = TimeOfDay.now();
  final current = now.hour * 60 + now.minute;
  return current >= from && current <= to;
}

class Details extends StatelessWidget {
  final Directory d;
  final Spot spot;
  const Details(this.d, this.spot, {super.key});

  void _directions(BuildContext context, Spot s) => launchUri(
    context,
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': s.address,
    }),
  );

  void _call(BuildContext context, Spot s) => launchUri(
    context,
    Uri.parse('tel:+251${s.phone.isEmpty ? '911234567' : s.phone}'),
  );

  void _telegram(BuildContext context, Spot s) {
    if (s.telegram.isEmpty) {
      message(context, 'No Telegram link saved for this place.');
      return;
    }
    launchUri(context, Uri.https('t.me', s.telegram));
  }

  void _whatsapp(BuildContext context, Spot s) {
    if (s.whatsapp.isEmpty) {
      message(context, 'No WhatsApp number saved for this place.');
      return;
    }
    final digits = s.whatsapp.replaceAll(RegExp(r'[^0-9]'), '');
    launchUri(context, Uri.parse('https://wa.me/$digits'));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) {
      final s = spot;
      final scheme = Theme.of(context).colorScheme;
      final rating = d.rating(s);
      final count = d.forSpot(s).length;
      final open = openNow(s);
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
                                text:
                                    '${s.name} — ${s.area}, Addis Ababa. ${s.about}',
                              ),
                            );
                            if (context.mounted) {
                              message(
                                context,
                                'Copied place summary to share',
                              );
                            }
                          },
                          icon: const Icon(Icons.ios_share_rounded, size: 20),
                        ),
                        gutter,
                        Bookmark(d, s),
                        gutter,
                      ],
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
                                    ' ${s.area}, Addis Ababa',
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
                        Text('About this spot', style: display(24)),
                        space,
                        Text(
                          s.about,
                          style: const TextStyle(fontSize: 16, height: 1.6),
                        ),
                        space,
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
                        Panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Connect', style: display(21)),
                              space,
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      onPressed: () => _telegram(context, s),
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
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      onPressed: () => _whatsapp(context, s),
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
                          ),
                        ),
                        Panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                                      color: (open
                                              ? scheme.primary
                                              : scheme.error)
                                          .withValues(alpha: .15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      open ? 'OPEN NOW' : 'CLOSED NOW',
                                      style: label.copyWith(
                                        fontSize: 9,
                                        letterSpacing: 1.2,
                                        color: open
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
                      PageList([
                        Panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                height: 190,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: RadialGradient(
                                    center: const Alignment(0, -.1),
                                    radius: .95,
                                    colors: [
                                      scheme.primary.withValues(alpha: .26),
                                      scheme.primary.withValues(alpha: .05),
                                    ],
                                  ),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      top: -18,
                                      right: -18,
                                      child: Icon(
                                        Icons.explore_outlined,
                                        size: 120,
                                        color: scheme.primary.withValues(
                                          alpha: .12,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 52,
                                      color: gold,
                                    ),
                                    Positioned(
                                      bottom: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: scheme.surface.withValues(
                                            alpha: .92,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                        ),
                                        child: Text(
                                          '${s.latitude.toStringAsFixed(4)}° N, ${s.longitude.toStringAsFixed(4)}° E',
                                          style: strong.copyWith(fontSize: 11),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              space,
                              Text('Location & Directions', style: display(22)),
                              const SizedBox(height: 4),
                              Text(
                                '${s.area}, Addis Ababa, Ethiopia',
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Panel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Address details', style: display(20)),
                              const SizedBox(height: 10),
                              Text(s.area, style: strong),
                              const SizedBox(height: 4),
                              Text(
                                s.address,
                                style: const TextStyle(height: 1.45),
                              ),
                              space,
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () => _directions(context, s),
                                      icon: const Icon(Icons.directions),
                                      label: const Text(
                                        'Directions',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Tooltip(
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
                                ],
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

class _ReviewSection extends StatefulWidget {
  final Directory d;
  final Spot s;
  const _ReviewSection({required this.d, required this.s});
  @override
  State<_ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<_ReviewSection> {
  int stars = 5;
  final author = TextEditingController();
  final feedback = TextEditingController();
  String photo = '';
  bool posted = false;

  @override
  void initState() {
    super.initState();
    author.text = widget.d.profile;
  }

  @override
  void dispose() {
    author.dispose();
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
                        style: display(46).copyWith(
                          color: gold,
                          fontWeight: FontWeight.w800,
                        ),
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
                TextFormField(
                  controller: author,
                  decoration: const InputDecoration(
                    labelText: 'Your name (optional)',
                  ),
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
                        child: Image.memory(
                          base64Decode(photo),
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
                      final picked = await pickPhoto(context);
                      if (picked != null && mounted) {
                        setState(() => photo = picked);
                      }
                    },
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      photo.isEmpty ? 'Add a photo (optional)' : 'Change photo',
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
                FilledButton(
                  onPressed: feedback.text.trim().isEmpty
                      ? null
                      : () {
                          d.addReview(
                            s.id,
                            stars,
                            feedback.text.trim(),
                            author.text,
                            photo: photo,
                          );
                          feedback.clear();
                          author.text = '';
                          setState(() {
                            photo = '';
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
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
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
                'You are viewing all reviews saved on this device.',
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
          Text(r.note, style: const TextStyle(height: 1.5)),
          if (r.photo.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                base64Decode(r.photo),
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
              r.helpful = !r.helpful;
              d.persist();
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
          Text(r.note, style: const TextStyle(height: 1.5)),
          if (r.photo.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                base64Decode(r.photo),
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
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
