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

class Talks extends StatelessWidget {
  final Directory d;
  const Talks(this.d, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) {
      final scheme = Theme.of(context).colorScheme;
      final title = d.tr('Talks', 'ውይይቶች', 'Haasawaa');
      if (d.needsSignIn) {
        return PageList([
          const SizedBox(height: 8),
          Row(
            children: [
              menuButton(context, d),
              gutter,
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
      return PageList([
        const SizedBox(height: 8),
        Row(
          children: [
            menuButton(context, d),
            gutter,
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title, style: display(27)),
              ),
            ),
            if (d.online)
              IconButton(
                tooltip: d.tr('Refresh talks', 'ውይይቶችን አድስ', 'Haasawa haaromsi'),
                onPressed: d.loadingTalks ? null : () => d.refreshTalks(),
                icon: d.loadingTalks
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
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
        ),
        space,
        if (d.talksFailed)
          Panel(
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
                  label: Text(
                    d.tr('Retry', 'እንደገና ይሞክሩ', 'Irra deebi’i'),
                  ),
                ),
              ],
            ),
          )
        else if (d.talks.isEmpty)
          Panel(
            Column(
              children: [
                space,
                const Icon(Icons.forum_outlined, size: 48, color: gold),
                space,
                Text(
                  d.tr(
                    'No talks yet',
                    'እስካሁን ውይይት የለም',
                    'Hanga ammaatti haasawaan hin jiru',
                  ),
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
          )
        else
          ...d.talks.map((talk) => _TalkTile(d: d, talk: talk)),
      ]);
    },
  );
}

class _TalkTile extends StatelessWidget {
  final Directory d;
  final Talk talk;
  const _TalkTile({required this.d, required this.talk});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stamp = _talkStamp(talk.updatedAt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => open(context, TalkPage(d, talk)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                _TalkAvatar(d: d, talk: talk, radius: 25),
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
                              style: strong.copyWith(fontSize: 15),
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
                          height: 1.3,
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
  const TalkPage(this.d, this.talk, {super.key});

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
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: ListenableBuilder(
          listenable: d,
          builder: (context, _) {
            final owner = _talkOwner(d, talk);
            final listing = d.listingFor(talk.listingId);
            final subtitle = owner
                ? _talkListingName(d, talk)
                : listing == null
                ? talk.listingName
                : '${listing.category} · ${listing.isService ? listing.locationLabel : listing.area}';
            return Row(
              children: [
                _TalkAvatar(d: d, talk: talk, radius: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _talkTitle(d, talk),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: strong.copyWith(fontSize: 16),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: d,
              builder: (context, _) => Column(
                children: [
                  Expanded(child: _messages(context)),
                  _composer(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _messages(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final messages = talk.messages;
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
    final rows = entries.reversed.toList();
    return ListView.builder(
      controller: scroll,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final entry = rows[index];
        if (entry is String) {
          return Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(14),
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
        final item = entry as TalkMessage;
        return _TalkBubble(mine: item.senderId == d.myId, message: item);
      },
    );
  }

  Widget _composer(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
    );
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: .35),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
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
              decoration: InputDecoration(
                hintText: d.tr('Message…', 'መልእክት…', 'Ergaa…'),
                counterText: '',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: shape,
                enabledBorder: shape,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: scheme.primary, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: d.tr('Send message', 'መልእክት ላክ', 'Ergaa ergi'),
            onPressed: sending ? null : send,
            style: IconButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              minimumSize: const Size(46, 46),
            ),
            icon: const Icon(Icons.send_rounded, size: 20),
          ),
        ],
      ),
    );
  }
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
          maxWidth: MediaQuery.sizeOf(context).width * .78,
        ),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(14, 9, 12, 7),
        decoration: BoxDecoration(
          color: mine ? scheme.primary : scheme.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          border: mine
              ? null
              : Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .45),
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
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
              const SizedBox(height: 3),
              Text(
                clock,
                style: TextStyle(
                  fontSize: 10.5,
                  color: mine
                      ? foreground.withValues(alpha: .75)
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
