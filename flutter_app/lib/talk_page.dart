part of 'main.dart';

String _talkTwo(int value) => value.toString().padLeft(2, '0');

bool _sameTalkDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _talkClock(int at) {
  if (at <= 0) return '';
  final time = DateTime.fromMillisecondsSinceEpoch(at);
  return '${_talkTwo(time.hour)}:${_talkTwo(time.minute)}';
}

String _talkStamp(int at) {
  if (at <= 0) return '';
  final time = DateTime.fromMillisecondsSinceEpoch(at);
  final now = DateTime.now();
  if (_sameTalkDay(time, now)) return _talkClock(at);
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  if (_sameTalkDay(time, yesterday)) return 'Yesterday';
  final day = '${_talkTwo(time.day)}/${_talkTwo(time.month)}';
  return time.year == now.year ? day : '$day/${_talkTwo(time.year % 100)}';
}

String _talkDay(Directory d, int at) {
  if (at <= 0) return '';
  final time = DateTime.fromMillisecondsSinceEpoch(at);
  final now = DateTime.now();
  if (_sameTalkDay(time, now)) return d.tr('Today', 'ዛሬ', 'Har’a');
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  if (_sameTalkDay(time, yesterday)) {
    return d.tr('Yesterday', 'ትናንት', 'Kaleessa');
  }
  return '${_talkTwo(time.day)}/${_talkTwo(time.month)}/${time.year}';
}

bool _talkOwner(Directory d, Talk talk) =>
    d.listingFor(talk.listingId)?.owned ?? false;

String _talkListingName(Directory d, Talk talk) {
  final listing = d.listingFor(talk.listingId);
  if (listing != null) return listing.name;
  return talk.listingName.trim().isEmpty
      ? d.tr('Listing', 'ዝርዝር', 'Tarree')
      : talk.listingName;
}

String _talkTitle(Directory d, Talk talk) {
  if (_talkOwner(d, talk)) {
    return talk.customerName.trim().isEmpty
        ? d.tr('Customer', 'ደንበኛ', 'Maamila')
        : talk.customerName;
  }
  return _talkListingName(d, talk);
}

String _talkPreview(Directory d, Talk talk) {
  final last = talk.lastMessage;
  final body = last == null
      ? ''
      : last.body.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (_talkOwner(d, talk)) {
    final hello = d.tr('Say hello', 'ሰላም በል', 'Akkam jedhi');
    final listing = _talkListingName(d, talk);
    return listing.isEmpty ? (body.isEmpty ? hello : body) : '$listing · ${body.isEmpty ? hello : body}';
  }
  if (last == null) return d.tr('Say hello', 'ሰላም በል', 'Akkam jedhi');
  final mine = last.senderId == d.myId;
  return mine ? '${d.tr('You', 'እርስዎ', 'Ati')}: $body' : body;
}

class Talks extends StatefulWidget {
  final Directory d;
  const Talks(this.d, {super.key});

  @override
  State<Talks> createState() => _TalksState();
}

class _TalksState extends State<Talks> {
  String? selected;

  Directory get d => widget.d;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) {
      final scheme = Theme.of(context).colorScheme;
      if (d.needsSignIn) return _signIn(context, scheme);
      if (wideScreen(context)) return _wide(context, scheme);
      return _narrow(context, scheme);
    },
  );

  Widget _signIn(BuildContext context, ColorScheme scheme) {
    final title = d.tr('Talks', 'ውይይቶች', 'Haasawaa');
    return PageList(width: wideScreen(context) ? 520.0 : 680.0, [
      const SizedBox(height: 8),
      Row(
        children: [
          if (!wideScreen(context)) ...[menuButton(context, d), gutter],
          Expanded(
            child: Text(
              title,
              style: display(27),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      space,
      Panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.forum_outlined, size: 48, color: gold),
            space,
            Text(
              d.tr(
                'Sign in to talk to shops and services.',
                'ከሱቆችና አገልግሎቶች ጋር ለመነጋገር ይግቡ።',
                'Sookii fi tajaajilawwan waliin haasa’uuf seeni.',
              ),
              textAlign: TextAlign.center,
            ),
            space,
            FilledButton.icon(
              onPressed: () => open(
                context,
                SignInPage(
                  client: d.store!.client,
                  reason: d.tr(
                    'Sign in to talk to shops and services.',
                    'ከሱቆችና አገልግሎቶች ጋር ለመነጋገር ይግቡ።',
                    'Sookii fi tajaajilawwan waliin haasa’uuf seeni.',
                  ),
                ),
              ),
              icon: const Icon(Icons.login_rounded),
              label: Text(d.tr('Sign in', 'ግባ', 'Seeni')),
            ),
          ],
        ),
      ),
    ]);
  }

  Widget _header(BuildContext context, ColorScheme scheme) {
    final title = d.tr('Talks', 'ውይይቶች', 'Haasawaa');
    return Row(
      children: [
        if (!wideScreen(context)) ...[menuButton(context, d), gutter],
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(title, style: display(27)),
          ),
        ),
        if (d.online)
          IconButton.filledTonal(
            tooltip: d.tr('Refresh talks', 'ውይይቶችን አድስ', 'Haasawa haaromsi'),
            style: IconButton.styleFrom(
              backgroundColor: scheme.primary.withValues(alpha: .1),
              foregroundColor: scheme.primary,
              disabledBackgroundColor: scheme.primary.withValues(alpha: .05),
              disabledForegroundColor: scheme.primary.withValues(alpha: .5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: d.loadingTalks ? null : () => d.refreshTalks(),
            icon: d.loadingTalks
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
      ],
    );
  }

  Widget _subtitle(BuildContext context, ColorScheme scheme) => Text(
    d.tr(
      'Your conversations with shops and services',
      'ከሱቆችና አገልግሎቶች ጋር ያሉዎት ውይይቶች',
      'Haasawaa sookii fi tajaajilawwan waliin qabdan',
    ),
    style: strong.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      fontVariations: const [FontVariation('wght', 500)],
      color: scheme.onSurfaceVariant,
    ),
  );

  Widget? _status(BuildContext context, ColorScheme scheme) {
    if (d.talksFailed) {
      return Panel(
        Column(
          children: [
            const Icon(Icons.cloud_off_rounded, size: 44, color: gold),
            space,
            Text(
              d.tr(
                'Could not load your talks.',
                'ውይይቶችዎን መጫን አልተቻለም።',
                'Haasawaa keessan fe’uu hin danda’amne.',
              ),
              textAlign: TextAlign.center,
              style: strong,
            ),
            const SizedBox(height: 6),
            Text(
              d.tr(
                'Check your connection and try again.',
                'ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።',
                'Walitti hidhamiinsa keessan mirkaneessaa irra deebi’aa yaalaa.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            space,
            FilledButton.icon(
              onPressed: d.loadingTalks ? null : () => d.refreshTalks(),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(d.tr('Retry', 'እንደገና ይሞክሩ', 'Irra deebi’i')),
            ),
          ],
        ),
      );
    }
    if (d.talks.isEmpty) {
      return Panel(
        Column(
          children: [
            space,
            CircleAvatar(
              radius: 30,
              backgroundColor: scheme.primary.withValues(alpha: .1),
              child: Icon(
                Icons.forum_outlined,
                size: 28,
                color: scheme.primary,
              ),
            ),
            space,
            Text(
              d.tr(
                'No talks yet',
                'እስካሁን ውይይት የለም',
                'Hanga ammaatti haasawaan hin jiru',
              ),
              textAlign: TextAlign.center,
              style: display(22),
            ),
            const SizedBox(height: 8),
            Text(
              d.tr(
                'Open a listing and tap Talk to start a chat with a shop or service.',
                'ዝርዝር ይክፈቱና Talk ን ተጭነው ከሱቅ ወይም ከአገልግሎት ጋር ውይይት ይጀምሩ።',
                'Tarree banaa Talk tuquun sookii ykn tajaajila waliin haasawa jalqabaa.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
            ),
            space,
          ],
        ),
      );
    }
    return null;
  }

  Widget _narrow(BuildContext context, ColorScheme scheme) {
    final status = _status(context, scheme);
    return PageList([
      const SizedBox(height: 8),
      _header(context, scheme),
      const SizedBox(height: 4),
      _subtitle(context, scheme),
      space,
      if (status != null)
        status
      else
        for (final (i, talk) in d.talks.indexed)
          Reveal(step: i, child: _TalkTile(d: d, talk: talk)),
    ]);
  }

  Widget _wide(BuildContext context, ColorScheme scheme) {
    final status = _status(context, scheme);
    final talks = d.talks;
    final current = status != null
        ? null
        : talks.where((talk) => talk.id == selected).firstOrNull ??
              talks.firstOrNull;
    final hairline = scheme.outlineVariant.withValues(alpha: .35);
    return SizedBox.expand(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 344,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 16, 4),
                  child: _header(context, scheme),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: _subtitle(context, scheme),
                ),
                Divider(height: 1, thickness: 1, color: hairline),
                Expanded(
                  child: status != null
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          child: status,
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                          children: [
                            for (final (i, talk) in talks.indexed)
                              Reveal(
                                step: i,
                                child: _TalkTile(
                                  d: d,
                                  talk: talk,
                                  selected: talk.id == current?.id,
                                  onTap: () =>
                                      setState(() => selected = talk.id),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: hairline),
          Expanded(
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, .015),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: current == null
                  ? KeyedSubtree(
                      key: const ValueKey('talk-placeholder'),
                      child: _placeholder(context, scheme),
                    )
                  : TalkPage(
                      d,
                      current,
                      embedded: true,
                      key: ValueKey(current.id),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder(BuildContext context, ColorScheme scheme) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: scheme.primary.withValues(alpha: .1),
            child: Icon(
              Icons.forum_outlined,
              size: 28,
              color: scheme.primary,
            ),
          ),
          space,
          Text(
            d.tr('Select a conversation', 'ውይይት ይምረጡ', 'Haasawa filadhaa'),
            textAlign: TextAlign.center,
            style: display(23),
          ),
          const SizedBox(height: 8),
          Text(
            d.tr(
              'Pick a chat from the list to read and reply.',
              'ለማንበብና ለመመለስ ከዝርዝሩ ውይይት ይምረጡ።',
              'Dubbisuufi deebisuuf haasawa tarree irraa filadhaa.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    ),
  );
}

class _TalkTile extends StatelessWidget {
  final Directory d;
  final Talk talk;
  final bool selected;
  final VoidCallback? onTap;
  const _TalkTile({
    required this.d,
    required this.talk,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stamp = _talkStamp(talk.updatedAt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: .1)
            : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected
                ? scheme.primary.withValues(alpha: .45)
                : scheme.outlineVariant.withValues(alpha: .35),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap ?? () => open(context, TalkPage(d, talk)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                _TalkAvatar(d: d, talk: talk, radius: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _talkTitle(d, talk),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: strong.copyWith(fontSize: 15.5),
                            ),
                          ),
                          if (stamp.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              stamp,
                              style: strong.copyWith(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                fontVariations: const [
                                  FontVariation('wght', 500),
                                ],
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _talkPreview(d, talk),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.35,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TalkAvatar extends StatelessWidget {
  final Directory d;
  final Talk talk;
  final double radius;
  const _TalkAvatar({required this.d, required this.talk, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    if (_talkOwner(d, talk)) {
      final name = talk.customerName.trim().isEmpty
          ? _talkTitle(d, talk)
          : talk.customerName.trim();
      final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
      return CircleAvatar(
        radius: radius,
        backgroundColor: gold,
        child: Text(
          letter,
          style: display(radius * .8).copyWith(color: const Color(0xff143b2e)),
        ),
      );
    }
    final listing = d.listingFor(talk.listingId);
    final IconData icon;
    if (listing == null) {
      icon = Icons.storefront_rounded;
    } else if (listing.isService) {
      icon = _serviceIcons[listing.category] ?? Icons.home_repair_service_outlined;
    } else {
      final index = categories.indexOf(listing.category);
      icon = index < 0 ? Icons.storefront_rounded : categoryIcons[index];
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: pine,
      child: Icon(icon, color: gold, size: radius * 1.05),
    );
  }
}

class TalkPage extends StatefulWidget {
  final Directory d;
  final Talk talk;
  final bool embedded;
  const TalkPage(this.d, this.talk, {super.key, this.embedded = false});

  @override
  State<TalkPage> createState() => _TalkPageState();
}

class _TalkPageState extends State<TalkPage> {
  final input = TextEditingController();
  final scroll = ScrollController();
  Timer? poll;
  bool sending = false;

  Directory get d => widget.d;
  Talk get talk => widget.talk;

  @override
  void initState() {
    super.initState();
    if (d.online && !d.needsSignIn) {
      d.watchTalks();
      d.refreshTalk(talk);
      // Realtime delivers messages instantly; this slower check is a fallback
      // for when the realtime channel is unavailable or reconnecting.
      poll = Timer.periodic(const Duration(seconds: 10), (_) {
        if (mounted) d.refreshTalk(talk);
      });
    }
  }

  @override
  void dispose() {
    poll?.cancel();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || sending) return;
    setState(() => sending = true);
    final sent = await d.sendTalkMessage(talk, text);
    if (!mounted) return;
    setState(() => sending = false);
    if (!sent) {
      message(
        context,
        d.tr(
          'Could not send the message. Check your connection and try again.',
          'መልእክቱን መላክ አልተቻለም። ግንኙነትዎን ያረጋግጡና እንደገና ይሞክሩ።',
          'Ergaan erguu hin danda’amne. Walitti hidhamiinsa keessan mirkaneessaa irra deebi’aa yaalaa.',
        ),
      );
      return;
    }
    input.clear();
    if (scroll.hasClients) {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canvas = scheme.primary.withValues(alpha: .05);
    final column = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: wideScreen(context) ? 860.0 : 720.0,
        ),
        child: ListenableBuilder(
          listenable: d,
          builder: (context, _) => Column(
            children: [
              _header(context),
              Expanded(child: _messages(context)),
              _composer(context),
            ],
          ),
        ),
      ),
    );
    if (widget.embedded) return ColoredBox(color: canvas, child: column);
    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(child: column),
    );
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final owner = _talkOwner(d, talk);
    final listing = d.listingFor(talk.listingId);
    final subtitle = owner
        ? _talkListingName(d, talk)
        : listing == null
        ? talk.listingName
        : '${listing.category} · ${listing.isService ? listing.locationLabel : listing.area}';
    return Container(
      padding: EdgeInsets.fromLTRB(
        widget.embedded ? 16 : 4,
        widget.embedded ? 10 : 2,
        16,
        8,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: .3),
          ),
        ),
      ),
      child: Row(
        children: [
          if (!widget.embedded) BackButton(color: scheme.onSurface),
          _TalkAvatar(d: d, talk: talk, radius: 20),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _talkTitle(d, talk),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: strong.copyWith(fontSize: 16.5),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _messages(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final messages = [...talk.messages]
      ..sort((a, b) => a.at.compareTo(b.at));
    if (messages.isEmpty) {
      final owner = _talkOwner(d, talk);
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: scheme.primary.withValues(alpha: .1),
                child: Icon(
                  Icons.forum_outlined,
                  size: 30,
                  color: scheme.primary,
                ),
              ),
              space,
              Text(
                d.tr(
                  'No messages yet',
                  'እስካሁን መልእክት የለም',
                  'Ergaan hanga ammaatti hin jiru',
                ),
                style: display(22),
              ),
              const SizedBox(height: 8),
              Text(
                owner
                    ? d.tr(
                        'Reply when a customer writes to you.',
                        'ደንበኛ ሲጽፍልዎ መልስ ይስጡ።',
                        'Maamilli yeroo isinii barreessu deebisaa.',
                      )
                    : d.tr(
                        'Say hello and ask about stock, prices or hours.',
                        'ሰላም በሉ፣ ስለ ዕቃ፣ ዋጋ ወይም የሥራ ሰዓት ይጠይቁ።',
                        'Akkam jedhaa, waa’ee meeshaa, gatii ykn sa’aatii gaafadhaa.',
                      ),
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }
    final entries = <Object>[];
    String? day;
    for (final item in messages) {
      final label = _talkDay(d, item.at);
      if (label.isNotEmpty && label != day) {
        entries.add(label);
        day = label;
      }
      entries.add(item);
    }
    final rows = entries.reversed.toList()..add(const _TalkNotice());
    return ListView.builder(
      controller: scroll,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final entry = rows[index];
        if (entry is String) {
          return Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: .92),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .35),
                ),
              ),
              child: Text(
                entry,
                style: strong.copyWith(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }
        if (entry is _TalkNotice) {
          return Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 12,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    d.tr(
                      'Only you and this listing can read this chat.',
                      'ይህን ውይይት እርስዎና ይህ መዝገብ ብቻ ማንበብ ይችላሉ።',
                      'Haasawa kana isinii fi galmeen kun qofa dubbisuu dandeessu.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final item = entry as TalkMessage;
        return _TalkBubble(mine: item.senderId == d.myId, message: item);
      },
    );
  }

  Widget _composer(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(28);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .07),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.compose(
              inner: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              outer: ColorFilter.mode(
                pageBackground(context).withValues(alpha: .62),
                BlendMode.srcOver,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 2000,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => send(),
                      cursorColor: scheme.primary,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.35,
                        color: scheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: d.tr('Message…', 'መልእክት…', 'Ergaa…'),
                        counterText: '',
                        filled: false,
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.fromLTRB(
                          14,
                          12,
                          8,
                          12,
                        ),
                        hintStyle: TextStyle(
                          fontSize: 15,
                          color: scheme.onSurfaceVariant.withValues(alpha: .75),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: input,
                    builder: (context, value, _) {
                      final active = value.text.trim().isNotEmpty;
                      return IconButton(
                        tooltip: d.tr(
                          'Send message',
                          'መልእክት ላክ',
                          'Ergaa ergi',
                        ),
                        onPressed: send,
                        style: IconButton.styleFrom(
                          backgroundColor: active
                              ? scheme.primary
                              : scheme.primary.withValues(alpha: .12),
                          foregroundColor: active
                              ? scheme.onPrimary
                              : scheme.primary.withValues(alpha: .45),
                          minimumSize: const Size(44, 44),
                          maximumSize: const Size(44, 44),
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: const CircleBorder(),
                        ),
                        icon: sending
                            ? SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: scheme.onPrimary,
                                ),
                              )
                            : const Icon(Icons.arrow_upward_rounded, size: 22),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TalkNotice {
  const _TalkNotice();
}

class _TalkBubble extends StatelessWidget {
  final bool mine;
  final TalkMessage message;
  const _TalkBubble({required this.mine, required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = mine ? scheme.onPrimary : scheme.onSurface;
    final clock = _talkClock(message.at);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: math.min(520.0, MediaQuery.sizeOf(context).width * .8),
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 9, 12, 7),
        decoration: BoxDecoration(
          color: mine ? scheme.primary : scheme.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(mine ? 20 : 5),
            bottomRight: Radius.circular(mine ? 5 : 20),
          ),
          border: mine
              ? null
              : Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .4),
                ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xff0b2a20).withValues(
                alpha: mine ? .12 : .05,
              ),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: SelectableText(
                message.body,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  color: foreground,
                ),
              ),
            ),
            if (clock.isNotEmpty) ...[
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 1),
                child: Text(
                  clock,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: mine
                        ? foreground.withValues(alpha: .72)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
