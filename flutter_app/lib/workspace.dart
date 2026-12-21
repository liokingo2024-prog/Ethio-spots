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
                    child: Text(
                      'ES',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ethio-spots Pro',
                        style: strong.copyWith(fontSize: 16),
                      ),
                      Text(
                        'Version 2.4.0',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(t(d, 'myShops')),
              onTap: () {
                Navigator.pop(context);
                onTab(2);
              },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_border_rounded),
              title: Text(d.tr('Saved', 'የተቀመጡ', 'Kuufame')),
              onTap: () {
                Navigator.pop(context);
                onTab(1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.explore_outlined),
              title: Text(d.tr('Explore', 'ያስሱ', 'Sakatta’i')),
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
                  color: d.language == i
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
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
                  Icon(
                    Icons.offline_bolt_outlined,
                    size: 16,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      t(d, 'offlineModeLabel'),
                      style: TextStyle(
                        fontSize: 11,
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
    );
  }
}

enum _ReviewFilter { all, unanswered, photo, critical, positive }

class Inbox extends StatefulWidget {
  final Directory d;
  final Spot? shop;
  const Inbox(this.d, {this.shop, super.key});

  @override
  State<Inbox> createState() => _InboxState();
}

class _InboxState extends State<Inbox> {
  late String shopId = widget.shop?.id ?? '';
  var filter = _ReviewFilter.all;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final reviews = d.inbox
            .where((r) => shopId.isEmpty || r.spot == shopId)
            .toList();
        final unanswered = reviews.where((r) => r.reply.isEmpty).length;
        final filters = {
          _ReviewFilter.all: d.tr('All', 'ሁሉም', 'Hunda'),
          _ReviewFilter.unanswered: d.tr(
            'Unanswered ($unanswered)',
            'ያልተመለሱ ($unanswered)',
            'Deebii hin arganne ($unanswered)',
          ),
          _ReviewFilter.photo: d.tr('With photos', 'ፎቶ ያላቸው', 'Suuraa qaban'),
          _ReviewFilter.critical: d.tr('1–3 stars', '1–3 ኮከብ', 'Urjii 1–3'),
          _ReviewFilter.positive: d.tr('4–5 stars', '4–5 ኮከብ', 'Urjii 4–5'),
        };
        final list = reviews.where(
          (r) => switch (filter) {
            _ReviewFilter.all => true,
            _ReviewFilter.unanswered => r.reply.isEmpty,
            _ReviewFilter.photo => r.photo.isNotEmpty,
            _ReviewFilter.critical => r.rating < 4,
            _ReviewFilter.positive => r.rating >= 4,
          },
        );
        return Scaffold(
          appBar: AppBar(title: Text(t(d, 'reviews'), style: display(24))),
          body: PageList([
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: shopId,
              style: strong.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 15,
              ),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
              items: [
                DropdownMenuItem(value: '', child: Text(t(d, 'allShops'))),
                for (final shop in d.shops)
                  DropdownMenuItem(
                    value: shop.id,
                    child: Text(shop.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => shopId = value ?? ''),
            ),
            space,
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final item in filters.entries)
                  ChoiceChip(
                    label: Text(
                      item.value,
                      style: strong.copyWith(fontSize: 12),
                    ),
                    shape: const StadiumBorder(),
                    selected: filter == item.key,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => filter = item.key),
                  ),
              ],
            ),
            space,
            if (list.isEmpty)
              Center(
                child: Text(
                  d.tr(
                    'No matching reviews.',
                    'የሚዛመድ አስተያየት የለም።',
                    'Yaadni walsimu hin jiru.',
                  ),
                ),
              ),
            for (final review in list) ReviewCard(d, review, owner: true),
          ]),
        );
      },
    );
  }
}

class ShopActivity extends StatelessWidget {
  final Directory d;
  const ShopActivity(this.d, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final views = d.tr('Views', 'እይታዎች', 'Ilaalcha');
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final shops = d.shops.toList();
        final reviews = d.inbox.toList();
        final average = reviews.isEmpty
            ? '—'
            : (reviews.fold(0, (sum, r) => sum + r.rating) / reviews.length)
                  .toStringAsFixed(1);
        final stats = {
          views: shops.fold(0, (sum, s) => sum + (d.views[s.id] ?? 0)),
          d.tr('Saved', 'የተቀመጡ', 'Kuufame'): shops
              .where((s) => d.saved.contains(s.id))
              .length,
          t(d, 'reviews'): reviews.length,
        };
        return Scaffold(
          appBar: AppBar(title: Text(t(d, 'activity'), style: display(24))),
          body: PageList([
            Text(
              d.tr('On this device', 'በዚህ መሣሪያ ላይ', 'Meeshaa kana irratti'),
              style: display(24),
            ),
            space,
            Panel(
              Row(
                children: [
                  for (final entry in stats.entries)
                    Expanded(
                      child: Column(
                        children: [
                          Text('${entry.value}', style: display(26)),
                          Text(
                            entry.key,
                            style: strong.copyWith(fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (reviews.isNotEmpty)
              Panel(
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Icon(Icons.star_rounded, color: gold, size: 28),
                          Text(average, style: display(32)),
                          Text(
                            d.tr('Avg. rating', 'አማካይ ደረጃ', 'Giddugaleessa'),
                            style: strong.copyWith(fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    gutter,
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: [
                          for (var star = 5; star >= 1; star--)
                            _ratingBar(
                              star,
                              reviews.where((r) => r.rating == star).length,
                              reviews.length,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (shops.isNotEmpty)
              Panel(
                Column(
                  children: [
                    for (final shop in shops)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(shop.name, style: strong),
                        subtitle: Text(
                          '$views · ${d.views[shop.id] ?? 0}     ${t(d, 'reviews')} · ${d.forSpot(shop).length}',
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: scheme.primary,
                        ),
                        onTap: () => open(context, Inbox(d, shop: shop)),
                      ),
                  ],
                ),
              ),
          ]),
        );
      },
    );
  }

  Widget _ratingBar(int star, int count, int total) => Row(
    children: [
      SizedBox(width: 16, child: Text('$star')),
      Expanded(
        child: LinearProgressIndicator(
          value: count / total,
          minHeight: 6,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      SizedBox(width: 32, child: Text('$count', textAlign: TextAlign.end)),
    ],
  );
}
