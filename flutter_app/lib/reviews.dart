part of 'main.dart';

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
