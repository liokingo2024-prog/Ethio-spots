part of 'main.dart';

String timeAgo(int at) {
  if (at == 0) return 'Recently';
  final diff = DateTime.now().millisecondsSinceEpoch - at;
  final mins = diff ~/ 60000;
  if (mins < 1) return 'Just now';
  if (mins < 60) return '${mins}m ago';
  final hours = mins ~/ 60;
  if (hours < 24) return '${hours}h ago';
  final days = hours ~/ 24;
  if (days < 7) return '${days}d ago';
  return '${days ~/ 7}w ago';
}

void aboutApp(BuildContext context) => showAboutDialog(
  context: context,
  applicationName: 'Ethio-spots',
  applicationVersion: '2.4.0',
  children: const [
    Text(
      'Ethio-spots version 2.4.0\nDiscover the heritage and hidden spots of Ethiopia.',
    ),
  ],
);

class AppDrawer extends StatelessWidget {
  final Directory d;
  final ValueChanged<int> onTab;
  const AppDrawer(this.d, {required this.onTab, super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: pine,
                    foregroundColor: gold,
                    child: Text('ES', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ethio-spots Pro', style: strong.copyWith(fontSize: 16)),
                      Text(
                        'Version 2.4.0',
                        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Dashboard'),
              onTap: () {
                Navigator.pop(context);
                open(context, Dashboard(d));
              },
            ),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Shop Management'),
              onTap: () {
                Navigator.pop(context);
                open(context, ManageShops(d));
              },
            ),
            ListTile(
              leading: const Icon(Icons.rate_review_outlined),
              title: const Text('Review Management'),
              onTap: () {
                Navigator.pop(context);
                open(context, ReviewsAdmin(d));
              },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_border_rounded),
              title: const Text('Saved Spots'),
              onTap: () {
                Navigator.pop(context);
                onTab(1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.explore_outlined),
              title: const Text('Discovery Home'),
              onTap: () {
                Navigator.pop(context);
                onTab(0);
              },
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
              child: Text('Language', style: strong.copyWith(fontSize: 13)),
            ),
            for (int i = 0; i < languages.length; i++)
              ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                leading: Icon(
                  d.language == i
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: d.language == i ? scheme.primary : scheme.onSurfaceVariant,
                ),
                title: Text(languages[i]),
                onTap: () {
                  d.language = i;
                  d.persist();
                  Navigator.pop(context);
                },
              ),
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Theme'),
              subtitle: Text(d.dark ? 'Dark mode on' : 'Light mode'),
              value: d.dark,
              onChanged: (v) {
                d.dark = v;
                d.persist();
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About App'),
              onTap: () => aboutApp(context),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: scheme.error),
              title: Text('Sign Out', style: TextStyle(color: scheme.error)),
              onTap: () {
                Navigator.pop(context);
                d.signOut();
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Row(
                children: [
                  Icon(Icons.offline_bolt_outlined, size: 16, color: scheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      t(d, 'offlineModeLabel'),
                      style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Dashboard extends StatelessWidget {
  final Directory d;
  const Dashboard(this.d, {super.key});

  Widget _stat(BuildContext context, IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: display(24)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final views = d.shops.fold(0, (n, s) => n + (d.views[s.id] ?? 0));
        final saved = d.shops.where((s) => d.saved.contains(s.id)).length;
        final ratings = d.inbox.map((r) => r.rating).toList();
        final avg = ratings.isEmpty
            ? 0.0
            : ratings.reduce((a, b) => a + b) / ratings.length;
        return Scaffold(
          appBar: AppBar(
            title: Text(d.tr('Dashboard', 'ዳሽቦርድ', 'Daashboordii')),
          ),
          body: PageList([
            Text(
              'Welcome back,',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text('Shop Status', style: display(30)),
            if (d.accountName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${d.accountName} · ${d.role == 'owner' ? 'Shop Owner' : 'Customer'}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            space,
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                color: pine,
                padding: const EdgeInsets.all(18),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.analytics_outlined, color: gold),
                            const Spacer(),
                            Text(
                              '+12% this month',
                              style: strong.copyWith(color: gold, fontSize: 12),
                            ),
                          ],
                        ),
                        space,
                        Text(
                          'Total Shop Views',
                          style: TextStyle(
                            color: paper.withValues(alpha: .78),
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '24.8k',
                          style: display(36).copyWith(color: paper),
                        ),
                      ],
                    ),
                    const Positioned(
                      right: -8,
                      bottom: -18,
                      child: Icon(Icons.trending_up, size: 92, color: Color(0x1affffff)),
                    ),
                  ],
                ),
              ),
            ),
            space,
            Row(
              children: [
                Expanded(
                  child: _stat(
                    context,
                    Icons.favorite_rounded,
                    'Total Likes',
                    '1,240',
                  ),
                ),
                gutter,
                Expanded(
                  child: _stat(context, Icons.star_rounded, 'Avg Rating', '4.9'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Text('Reviews', style: display(22)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '12',
                    style: strong.copyWith(color: scheme.primary, fontSize: 12),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => open(context, ReviewsAdmin(d)),
                  child: Text(
                    'View All',
                    style: TextStyle(color: gold, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const _MiniReview(
              'SA',
              'Sara Ahmed',
              'Tomoca Coffee',
              '5.0',
              '"The best coffee experience in Addis. The ambiance is perfect for business meetings."',
              Color(0xff7f2400),
              Color(0xffffb59d),
            ),
            const _MiniReview(
              'BK',
              'Brook Kebede',
              'Abyssinia Restaurant',
              '4.5',
              '"Authentic flavors and great service. Highly recommended for family dinners."',
              Color(0xffaf8d11),
              Color(0xffe9c349),
            ),
            const SizedBox(height: 12),
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.offline_bolt_outlined, size: 18, color: scheme.primary),
                      gutter,
                      Expanded(
                        child: Text(
                          t(d, 'offlineModeLabel'),
                          style: strong.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  space,
                  Text(
                    'On this device: $views views · $saved saved · Avg rating ${ratings.isEmpty ? '—' : avg.toStringAsFixed(1)}',
                    style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45),
                  ),
                  space,
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => open(context, ManageShops(d)),
                        icon: const Icon(Icons.storefront_outlined, size: 18),
                        label: const Text('Shop management'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => open(context, ReviewsAdmin(d)),
                        icon: const Icon(Icons.rate_review_outlined, size: 18),
                        label: const Text('Review management'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _MiniReview extends StatelessWidget {
  final String initials, name, shop, rating, comment;
  final Color avatarBg, avatarFg;
  const _MiniReview(
    this.initials,
    this.name,
    this.shop,
    this.rating,
    this.comment,
    this.avatarBg,
    this.avatarFg,
  );
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: avatarBg,
                foregroundColor: avatarFg,
                child: Text(initials, style: strong.copyWith(fontSize: 11)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: strong),
                    Text(
                      shop,
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.star_rounded, size: 15, color: gold),
              const SizedBox(width: 2),
              Text(rating, style: strong.copyWith(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Text(comment, style: const TextStyle(height: 1.5)),
        ],
      ),
    );
  }
}

class ManageShops extends StatelessWidget {
  final Directory d;
  const ManageShops(this.d, {super.key});

  Widget _shopCard(BuildContext context, Spot s) {
    final scheme = Theme.of(context).colorScheme;
    return Panel(
      Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox.square(dimension: 60, child: SpotImage(s)),
              ),
              gutter,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: strong),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (s.live ? scheme.primary : gold).withValues(
                              alpha: .2,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            s.live ? 'Live' : 'Pending',
                            style: strong.copyWith(
                              fontSize: 11,
                              color: s.live
                                  ? scheme.primary
                                  : const Color(0xff9a6b00),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.area,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit ${s.name}',
                onPressed: () => open(context, Editor(d, spot: s)),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete ${s.name}',
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete shop?'),
                      content: Text('Remove ${s.name} from this device?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    d.spots.remove(s);
                    d.reviews.removeWhere((r) => r.spot == s.id);
                    d.persist();
                  }
                },
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              s.live ? 'Live listing' : 'Pending listing',
              style: const TextStyle(fontSize: 14),
            ),
            subtitle: Text(
              s.live ? 'Visible in Explore' : 'Hidden from Explore',
              style: const TextStyle(fontSize: 12),
            ),
            value: s.live,
            onChanged: (v) {
              s.live = v;
              d.persist();
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                d.views[s.id] = (d.views[s.id] ?? 0) + 1;
                d.persist();
                open(context, Details(d, s));
              },
              child: const Text('View listing'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final shops = d.shops.toList();
        return Scaffold(
          appBar: AppBar(
            title: Text(d.tr('Your Shops', 'የእኔ ሱቆች', 'Suuqota Keessan')),
            actions: [
              IconButton(
                tooltip: 'Add shop',
                onPressed: () => open(context, Editor(d)),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: 'Add shop',
            onPressed: () => open(context, Editor(d)),
            child: const Icon(Icons.add),
          ),
          body: PageList([
            Text('Manage Your Shops', style: display(28)),
            const SizedBox(height: 4),
            const Text('Oversee your business listings across Ethiopia.'),
            space,
            if (shops.isEmpty)
              Panel(
                Column(
                  children: [
                    space,
                    const Icon(Icons.storefront_outlined, size: 48, color: gold),
                    space,
                    const Text('No shops listed yet.', style: strong),
                    space,
                    FilledButton.icon(
                      onPressed: () => open(context, Editor(d)),
                      icon: const Icon(Icons.add),
                      label: const Text('Add shop'),
                    ),
                  ],
                ),
              ),
            for (final s in shops) _shopCard(context, s),
            space,
            Center(
              child: Column(
                children: [
                  Text(
                    'Need to list more branches?',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  TextButton(
                    onPressed: () => message(
                      context,
                      'Request a business expansion — noted on this device for the local demo.',
                    ),
                    child: const Text('Request a business expansion.'),
                  ),
                ],
              ),
            ),
          ]),
        );
      },
    );
  }
}

class ReviewsAdmin extends StatefulWidget {
  final Directory d;
  const ReviewsAdmin(this.d, {super.key});
  @override
  State<ReviewsAdmin> createState() => _ReviewsAdminState();
}

class _ReviewsAdminState extends State<ReviewsAdmin> {
  String filter = 'All Reviews';

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final all = d.reviews.toList();
        final list = all.where((r) {
          if (filter == 'With Photos') return r.photo.isNotEmpty;
          if (filter == 'Critical') return r.rating <= 3;
          if (filter == 'Positive') return r.rating >= 4;
          return true;
        }).toList();
        final avg = all.isEmpty
            ? 0.0
            : all.map((r) => r.rating).reduce((a, b) => a + b) / all.length;
        int countFor(int star) => all.where((r) => r.rating == star).length;
        return Scaffold(
          appBar: AppBar(title: const Text('Reviews')),
          body: PageList([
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
                                size: 17,
                                color: gold,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${all.length} reviews',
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
                                      value: all.isEmpty
                                          ? 0
                                          : countFor(star) / all.length,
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
                                    all.isEmpty
                                        ? '0%'
                                        : '${((countFor(star) / all.length) * 100).round()}%',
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
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final f in const [
                  'All Reviews',
                  'With Photos',
                  'Critical',
                  'Positive',
                ])
                  ChoiceChip(
                    shape: const StadiumBorder(),
                    side: BorderSide.none,
                    showCheckmark: false,
                    selectedColor: scheme.primary,
                    labelStyle: strong.copyWith(
                      color: filter == f ? scheme.onPrimary : scheme.onSurface,
                      fontSize: 12,
                    ),
                    label: Text(f),
                    selected: filter == f,
                    onSelected: (_) => setState(() => filter = f),
                  ),
              ],
            ),
            space,
            if (list.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No matching reviews.'),
                ),
              ),
            for (final r in list) ReviewCard(d, r, owner: true),
          ]),
        );
      },
    );
  }
}
