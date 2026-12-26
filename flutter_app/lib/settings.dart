part of 'main.dart';

class Settings extends StatelessWidget {
  final Directory d;
  final bool showHeading;
  const Settings(this.d, {super.key, this.showHeading = true});

  String get _name => d.needsSignIn
      ? 'Guest explorer'
      : d.profile.isEmpty
      ? (d.online ? 'Explorer' : 'Guest explorer')
      : d.profile;

  String get _email => d.online
      ? d.store!.client.auth.currentUser?.email ?? ''
      : '';

  String get _initials {
    if (d.needsSignIn) return '';
    final source = d.profile.trim().isNotEmpty ? d.profile.trim() : _email;
    final words = source
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    if (words.length == 1) {
      return words.first.characters.first.toUpperCase();
    }
    return '${words.first.characters.first}${words.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rowStyle = strong.copyWith(fontSize: 15);
    final divider = Divider(
      height: 22,
      thickness: 1,
      color: scheme.outlineVariant.withValues(alpha: .35),
    );
    return PageList([
      if (showHeading) ...[
        space,
        Text(d.tr('Profile', 'መገለጫ', 'Eenyummaa'), style: display(36)),
        space,
      ],
      Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff1b6751), Color(0xff0c3a2c)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: .08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: gold,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .2),
                      width: 2,
                    ),
                  ),
                  child: _initials.isEmpty
                      ? const Icon(
                          Icons.person_rounded,
                          size: 36,
                          color: Color(0xff143b2e),
                        )
                      : Text(
                          _initials,
                          style: display(
                            28,
                          ).copyWith(color: const Color(0xff143b2e)),
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name,
                        style: display(24).copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.needsSignIn
                            ? 'Browsing as guest. Sign in only for AI, listings and reviews.'
                            : d.online
                            ? (_email.isEmpty ? 'Signed in' : _email)
                            : 'Your profile is stored on this device.',
                        style: strong.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontVariations: const [FontVariation('wght', 500)],
                          color: Colors.white.withValues(alpha: .78),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (d.needsSignIn)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: const Color(0xff152f26),
                ),
                onPressed: () => open(
                  context,
                  SignInPage(
                    client: d.store!.client,
                    reason:
                        'Sign in to use AI chat, create or manage listings, and post reviews.',
                  ),
                ),
                icon: const Icon(Icons.login_rounded, size: 19),
                label: Text(d.tr('Sign in', 'ግባ', 'Seeni')),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .16),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () async {
                        final name = await ask(
                          context,
                          d,
                          d.online ? 'Profile' : 'Local profile',
                          'Display name',
                          initial: d.profile,
                        );
                        if (name != null) {
                          d.preferences(name: name);
                        }
                      },
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: Text(
                        !d.online && d.profile.isEmpty
                            ? 'Create local profile'
                            : 'Edit name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (d.online || d.profile.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: .38),
                        ),
                        minimumSize: const Size(48, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: ['Ethiopic'],
                          fontVariations: [FontVariation('wght', 700)],
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      onPressed: d.online
                          ? d.signOut
                          : () => d.preferences(name: ''),
                      icon: Icon(
                        d.online
                            ? Icons.logout_rounded
                            : Icons.swap_horiz_rounded,
                        size: 18,
                      ),
                      label: Text(
                        d.online ? 'Sign out' : 'Switch to guest',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
        child: Text(
          d.tr('Preferences', 'ምርጫዎች', 'Filannoowwan'),
          style: strong.copyWith(fontSize: 13, color: scheme.primary),
        ),
      ),
      Panel(
        Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.dark_mode_outlined),
              title: Text(
                d.tr('Dark mode', 'ጨለማ ገጽታ', 'Haala dukkanaa'),
                style: rowStyle,
              ),
              value: d.dark,
              onChanged: (v) {
                d.preferences(night: v);
              },
            ),
            divider,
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
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.language_rounded),
                title: Text(
                  d.tr('Navigation language', 'ቋንቋ', 'Afaan'),
                  style: rowStyle,
                ),
                subtitle: Text(
                  languages[d.language],
                  style: strong.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    fontVariations: const [FontVariation('wght', 500)],
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                trailing: const Icon(Icons.unfold_more_rounded),
              ),
            ),
            divider,
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(
                d.tr('About Ethio-spots', 'ስለ Ethio-spots', 'Waa’ee Ethio-spots'),
                style: rowStyle,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => aboutApp(context, d),
            ),
          ],
        ),
      ),
    ]);
  }
}

class ProfilePage extends StatelessWidget {
  final Directory d;
  const ProfilePage(this.d, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) => Scaffold(
      appBar: pageAppBar(
        context,
        title: Text(d.tr('Profile', 'መገለጫ', 'Eenyummaa'), style: display(24)),
      ),
      body: Settings(d, showHeading: false),
    ),
  );
}

Future<String?> ask(
  BuildContext context,
  Directory d,
  String title,
  String hint, {
  String initial = '',
}) async {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        decoration: InputDecoration(labelText: hint),
        onChanged: (s) => value = s,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(t(d, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
          },
          child: Text(t(d, 'save')),
        ),
      ],
    ),
  );
}
