part of 'main.dart';

typedef _Destination = ({String name, IconData icon, IconData selected});

List<_Destination> _destinations(Directory d) => [
  (
    name: d.tr('Explore', 'ያስሱ', 'Sakatta’i'),
    icon: Icons.explore_outlined,
    selected: Icons.explore_rounded,
  ),
  (
    name: d.tr('Talks', 'ውይይቶች', 'Haasawaa'),
    icon: Icons.chat_bubble_outline_rounded,
    selected: Icons.chat_bubble_rounded,
  ),
  (
    name: d.tr('Saved', 'የተቀመጡ', 'Kuufame'),
    icon: Icons.bookmark_border_rounded,
    selected: Icons.bookmark_rounded,
  ),
  (
    name: t(d, 'myListings'),
    icon: Icons.storefront_outlined,
    selected: Icons.storefront_rounded,
  ),
  (
    name: d.tr('Profile', 'መገለጫ', 'Eenyummaa'),
    icon: Icons.person_outline_rounded,
    selected: Icons.person_rounded,
  ),
];

class _AppNavigation extends StatelessWidget {
  final List<_Destination> destinations;
  final int index;
  final ValueChanged<int> onTab;
  const _AppNavigation(this.destinations, this.index, this.onTab);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              // Preserve contrast over photos while the listings scroll behind the tabs.
              filter: ImageFilter.compose(
                inner: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                outer: ColorFilter.mode(
                  Theme.of(
                    context,
                  ).scaffoldBackgroundColor.withValues(alpha: .58),
                  BlendMode.srcOver,
                ),
              ),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  iconTheme: WidgetStateProperty.resolveWith(
                    (states) => IconThemeData(
                      color: states.contains(WidgetState.selected)
                          ? gold
                          : scheme.onSurface,
                      size: 24,
                    ),
                  ),
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return strong.copyWith(
                      color: selected ? scheme.primary : scheme.onSurface,
                      fontSize: MediaQuery.sizeOf(context).width < 360
                          ? 10
                          : 11.5,
                      fontVariations: [
                        FontVariation('wght', selected ? 800 : 600),
                      ],
                    );
                  }),
                ),
                child: NavigationBar(
                  height: 72,
                  elevation: 0,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: pine,
                  indicatorShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  selectedIndex: index,
                  onDestinationSelected: onTab,
                  destinations: [
                    for (final dest in destinations)
                      NavigationDestination(
                        icon: Icon(dest.icon),
                        selectedIcon: Icon(dest.selected),
                        label: dest.name,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final Directory d;
  final List<_Destination> destinations;
  final int index;
  final ValueChanged<int> onTab;
  const _AppDrawer(this.d, this.destinations, this.index, this.onTab);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final saved = d.spots.where((s) => s.live && d.saved.contains(s.id)).length;
    final counts = {1: d.talks.length, 2: saved, 3: d.shops.length};
    final style = strong.copyWith(fontSize: 15);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return Drawer(
      backgroundColor: scheme.surface,
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _DrawerHeader(d),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, dest) in destinations.indexed)
                    ListTile(
                      shape: shape,
                      selected: i == index,
                      selectedColor: scheme.primary,
                      selectedTileColor: scheme.primary.withValues(alpha: .12),
                      leading: Icon(i == index ? dest.selected : dest.icon),
                      title: Text(dest.name, style: style),
                      trailing: counts.containsKey(i)
                          ? Text(
                              '${counts[i]}',
                              style: strong.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        onTab(i);
                      },
                    ),
                  const Divider(height: 28, indent: 16, endIndent: 16),
                  _PreferenceTiles(d, inDrawer: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppSidebar extends StatelessWidget {
  final Directory d;
  final List<({String name, IconData icon, IconData selected})> destinations;
  final int index;
  final ValueChanged<int> onTab;
  const AppSidebar(this.d, this.destinations, this.index, this.onTab, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final saved = d.spots.where((s) => s.live && d.saved.contains(s.id)).length;
    final counts = {1: d.talks.length, 2: saved, 3: d.shops.length};
    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          right: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: .4),
          ),
        ),
      ),
      child: SafeArea(
        right: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _SidebarHeader(d),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, dest) in destinations.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _SidebarItem(
                        destination: dest,
                        selected: i == index,
                        count: counts[i],
                        onTap: () => onTab(i),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 24, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _PreferenceTiles(d),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  final Directory d;
  const _SidebarHeader(this.d);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: pine,
      image: DecorationImage(
        image: AssetImage('assets/highlands.jpg'),
        fit: BoxFit.cover,
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x9906382b), Color(0xf506382b)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 19,
                  backgroundColor: pine,
                  child: Icon(
                    Icons.location_on_rounded,
                    color: gold,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ethio-spots',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: display(23).copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.offline_pin_outlined, size: 15, color: gold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    d.tr(
                      'Directory available offline',
                      'ማውጫው ያለ ኢንተርኔት ይሰራል',
                      'Galmeen interneetii malee ni hojjeta',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: strong.copyWith(fontSize: 11.5, color: paper),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _SidebarItem extends StatelessWidget {
  final _Destination destination;
  final bool selected;
  final int? count;
  final VoidCallback onTap;
  const _SidebarItem({
    required this.destination,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? scheme.primary.withValues(alpha: .1)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(
                selected ? destination.selected : destination.icon,
                size: 21,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  destination.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: strong.copyWith(
                    fontSize: 14.5,
                    color: selected ? scheme.primary : scheme.onSurface,
                    fontVariations: [
                      FontVariation('wght', selected ? 800 : 600),
                    ],
                  ),
                ),
              ),
              if (count != null && count! > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primary
                        : scheme.outlineVariant.withValues(alpha: .45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count',
                    style: strong.copyWith(
                      fontSize: 11,
                      color: selected
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PreferenceTiles extends StatelessWidget {
  final Directory d;
  final bool inDrawer;
  const _PreferenceTiles(this.d, {this.inDrawer = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = strong.copyWith(fontSize: 15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Text(
            d.tr('Preferences', 'ምርጫዎች', 'Filannoowwan'),
            style: strong.copyWith(fontSize: 13, color: scheme.primary),
          ),
        ),
        PopupMenuButton<int>(
          tooltip: d.tr('Change language', 'ቋንቋ ቀይር', 'Afaan jijjiiri'),
          initialValue: d.language,
          onSelected: (value) {
            d.preferences(locale: value);
          },
          itemBuilder: (_) => [
            for (final (i, language) in languages.indexed)
              PopupMenuItem(
                value: i,
                child: Row(
                  children: [
                    Expanded(child: Text(language, style: strong)),
                    if (d.language == i)
                      Icon(Icons.check_rounded, color: scheme.primary),
                  ],
                ),
              ),
          ],
          child: ListTile(
            leading: const Icon(Icons.language_rounded),
            title: Text(d.tr('Language', 'ቋንቋ', 'Afaan'), style: style),
            subtitle: Text(
              languages[d.language],
              style: strong.copyWith(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
            trailing: const Icon(Icons.unfold_more_rounded),
          ),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.dark_mode_outlined),
          title: Text(
            d.tr('Dark mode', 'ጨለማ ገጽታ', 'Haala dukkanaa'),
            style: style,
          ),
          value: d.dark,
          onChanged: (value) {
            d.preferences(night: value);
          },
        ),
        ListTile(
          leading: const Icon(Icons.info_outline_rounded),
          title: Text(
            d.tr('About Ethio-spots', 'ስለ Ethio-spots', 'Waa’ee Ethio-spots'),
            style: style,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => aboutApp(context, d),
        ),
        const Divider(height: 20, indent: 16, endIndent: 16),
        if (d.needsSignIn)
          ListTile(
            leading: const Icon(Icons.login_rounded),
            title: Text(d.tr('Sign in', 'ግባ', 'Seeni'), style: style),
            onTap: () {
              final nav = Navigator.of(context);
              if (inDrawer) Navigator.pop(context);
              nav.push(
                MaterialPageRoute(
                  builder: (_) => SignInPage(
                    client: d.store!.client,
                    reason:
                        'Sign in to use AI chat, manage listings and post reviews.',
                  ),
                ),
              );
            },
          )
        else
          ListTile(
            leading: Icon(Icons.logout_rounded, color: scheme.error),
            title: Text(
              d.tr('Sign out', 'ውጣ', 'Ba’i'),
              style: style.copyWith(color: scheme.error),
            ),
            onTap: () {
              if (inDrawer) Navigator.pop(context);
              d.signOut();
            },
          ),
      ],
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  final Directory d;
  const _DrawerHeader(this.d);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: pine,
      image: DecorationImage(
        image: AssetImage('assets/highlands.jpg'),
        fit: BoxFit.cover,
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x3304231b), Color(0xf506382b)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 12, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: pine,
                    child: Icon(Icons.location_on_rounded, color: gold),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: d.tr('Close menu', 'ምናሌውን ዝጋ', 'Baafata cufi'),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black38,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              space,
              Text(
                'Ethio-spots',
                style: display(30).copyWith(color: Colors.white),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.offline_pin_outlined, size: 16, color: gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      d.tr(
                        'Directory available offline',
                        'ማውጫው ያለ ኢንተርኔት ይሰራል',
                        'Galmeen interneetii malee ni hojjeta',
                      ),
                      style: strong.copyWith(fontSize: 12, color: paper),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
