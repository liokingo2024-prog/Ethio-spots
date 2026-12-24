part of 'main.dart';

class ShopAssistant extends StatefulWidget {
  final Directory d;
  final Spot? spot;
  final bool owner;
  final String initial;

  const ShopAssistant(
    this.d, {
    super.key,
    this.spot,
    this.owner = false,
    this.initial = '',
  });

  @override
  State<ShopAssistant> createState() => _ShopAssistantState();
}

class _ShopAssistantState extends State<ShopAssistant> {
  late final input = TextEditingController(text: widget.initial);
  final scroll = ScrollController();
  late ChatConversation chat;
  Directory get d => widget.d;
  late Spot? selected = widget.owner
      ? (d.shops.contains(widget.spot) ? widget.spot : d.shops.firstOrNull)
      : widget.spot;
  String? pending, error;
  ChatTurn? replacing;
  final activity = <ToolActivity>[];
  bool get localSearch => !widget.owner && selected == null && !d.api.available;
  bool get busy => pending != null;
  bool get adding => busy && replacing == null;
  String get chatScope =>
      widget.owner ? 'owner' : widget.spot == null ? 'explore' : 'shop';
  String? get scopeShopId => widget.owner ? selected?.id : widget.spot?.id;
  List<ChatTurn> get turns => chat.turns;

  @override
  void initState() {
    super.initState();
    chat =
        d.latestChat(chatScope, scopeShopId) ??
        d.newChat(chatScope, scopeShopId);
    if (chat.turns.isNotEmpty) scrollToLatest(animate: false);
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void clear() {
    setState(() {
      chat = d.newChat(chatScope, scopeShopId);
      origin = null;
      failed = null;
      input.clear();
      error = null;
    });
  }

  MapPoint? origin;
  ({String question, ChatTurn? replace})? failed;

  void scrollToLatest({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      final bottom = scroll.position.maxScrollExtent;
      if (!animate || MediaQuery.disableAnimationsOf(context)) {
        scroll.jumpTo(bottom);
      } else {
        scroll.animateTo(
          bottom,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> ask(String text, {ChatTurn? replace}) async {
    final question = text.trim();
    if (busy || question.isEmpty) return;
    final index = replace == null ? turns.length : turns.indexOf(replace);
    if (index < 0) return;
    final history = turns.take(index).toList();
    setState(() {
      pending = question;
      replacing = replace;
      activity.clear();
      error = null;
      failed = null;
      if (replace == null) input.clear();
    });
    if (replace == null) scrollToLatest(animate: false);
    try {
      final turn = await d.assistant.chat(
        question,
        shop: selected,
        owner: widget.owner,
        origin: origin,
        history: history,
        onActivity: (step) {
          if (!mounted) return;
          final nearBottom =
              !scroll.hasClients ||
              scroll.position.maxScrollExtent - scroll.position.pixels < 120;
          setState(() => activity.add(step));
          if (adding && nearBottom) scrollToLatest(animate: false);
        },
      );
      if (replace == null) {
        turns.add(turn);
      } else {
        turns[index] = turn;
      }
      if (mounted) setState(() {});
      if (replace == null) scrollToLatest();
      await d.saveChat(chat);
    } on AiError catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.message;
        failed = (question: question, replace: replace);
        if (replace == null) input.text = question;
      });
    } finally {
      if (mounted) {
        setState(() {
          pending = null;
          replacing = null;
          activity.clear();
        });
      }
    }
  }

  Future<void> chooseOrigin([ChatTurn? retry]) async {
    final pin = await open<MapPoint>(
      context,
      MapPickerPage(
        title: 'Starting point',
        latitude: origin?.latitude ?? 9.0192,
        longitude: origin?.longitude ?? 38.7525,
      ),
    );
    if (!mounted || pin == null) return;
    setState(() => origin = pin);
    if (retry != null) await ask(retry.question, replace: retry);
  }

  Future<void> deleteTurn(ChatTurn turn) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete exchange?'),
        content: const Text(
          'Remove this question and answer from the chat. Saved changes and posted replies will stay in place.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      turns.remove(turn);
      error = null;
      failed = null;
    });
    await d.saveChat(chat);
  }

  Future<void> openHistory() async {
    final picked = await showModalBottomSheet<ChatConversation>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _ChatHistorySheet(
        d: d,
        scope: chatScope,
        shopId: scopeShopId,
        activeId: chat.id,
        onDeleteActive: () {
          setState(() {
            chat = d.newChat(chatScope, scopeShopId);
            origin = null;
            failed = null;
            error = null;
          });
        },
      ),
    );
    if (!mounted || picked == null || picked.id == chat.id) return;
    setState(() {
      chat = picked;
      origin = null;
      failed = null;
      error = null;
    });
    scrollToLatest(animate: false);
  }

  Future<String?> editText(
    String title,
    String initial,
    String action, {
    String? note,
  }) {
    var value = initial;
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (note != null) ...[Text(note), space],
            TextFormField(
              initialValue: initial,
              autofocus: true,
              minLines: 2,
              maxLines: 6,
              maxLength: 1500,
              onChanged: (s) => value = s,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
            },
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<void> editTurn(ChatTurn turn) async {
    final value = await editText('Edit message', turn.question, 'Send');
    if (mounted && value != null) await ask(value, replace: turn);
  }

  Future<void> review(ChatTurn turn) async {
    final action = turn.proposal;
    if (!widget.owner || action == null || turn.applied) return;
    switch (action) {
      case ShopProposal():
        final original = action.original;
        if (original != null &&
            (original != selected || !d.shops.contains(original))) {
          message(context, 'This listing changed. Request a fresh draft.');
          return;
        }
        final saved = await open<Spot>(
          context,
          Editor(d, spot: original, proposal: action.fields),
        );
        if (!mounted || saved == null) return;
        if (original == null) {
          selected = saved;
          turn.applied = true;
          await d.saveChat(chat);
          if (mounted) clear();
          return;
        }
        selected = saved;
      case ReplyProposal():
        if (action.shop != selected || !action.isCurrent(d)) {
          message(context, 'This review changed. Request a fresh draft.');
          return;
        }
        final reply = await editText(
          'Review reply',
          action.text,
          'Post reply',
          note:
              '${action.shop.name} · ${action.review.rating}/5\n${action.review.note}'
              '${action.previous.isEmpty ? '' : '\n\nCurrent reply\n${action.previous}'}',
        );
        if (!mounted || reply == null) return;
        if (!action.isCurrent(d)) {
          message(context, 'This review changed. Request a fresh draft.');
          return;
        }
        if (!await d.reply(action.review, reply) || !mounted) return;
    }
    setState(() => turn.applied = true);
    await d.saveChat(chat);
  }

  Widget proposalButton(ChatTurn turn) {
    final action = turn.proposal!;
    final isReply = action is ReplyProposal;
    if (turn.applied) {
      return Text(isReply ? 'Reply posted' : 'Listing saved', style: strong);
    }
    return FilledButton.tonalIcon(
      onPressed: busy ? null : () => review(turn),
      icon: Icon(isReply ? Icons.reply : Icons.storefront_outlined),
      label: Text(switch (action) {
        ReplyProposal() => 'Review reply',
        ShopProposal(original: null) => 'Review new shop',
        ShopProposal() => 'Review changes',
      }),
    );
  }

  Widget turnActions(ChatTurn turn) {
    final scheme = Theme.of(context).colorScheme;
    Widget action(String tooltip, IconData icon, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 19),
          color: scheme.onSurfaceVariant,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        action(
          'Edit message',
          Icons.edit_outlined,
          busy ? null : () => editTurn(turn),
        ),
        action(
          'Retry response',
          Icons.refresh_rounded,
          busy ? null : () => ask(turn.question, replace: turn),
        ),
        action(
          'Delete exchange',
          Icons.delete_outline_rounded,
          busy ? null : () => deleteTurn(turn),
        ),
      ],
    );
  }

  Widget scope(Spot shop) {
    if (widget.owner) {
      return DropdownButtonFormField<Spot>(
        key: ObjectKey(shop),
        initialValue: shop,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: d.tr('Your listing', 'መዝገብዎ', 'Galmee keessan'),
        ),
        items: [
          for (final s in d.shops)
            DropdownMenuItem(
              value: s,
              child: Text(s.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: busy
            ? null
            : (value) {
                if (value == null || value == selected) return;
                selected = value;
                clear();
              },
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox.square(dimension: 48, child: SpotImage(shop)),
      ),
      title: Text(
        shop.name,
        style: strong,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        shop.locationLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget welcome() {
    final scheme = Theme.of(context).colorScheme;
    final prompts = widget.owner
        ? [
            if (selected != null) ...[
              'Improve my listing',
              'Summarize my reviews',
              'Show my views',
              'Draft a reply to the latest review',
            ],
            'Help me add a shop',
          ]
        : selected == null
        ? [
            'Quiet coffee in Bole',
            'Phone repair in Sebeta',
            'Plumber near me',
            if (!localSearch) ...[
              'An outdoor walk',
              'Dinner with live music',
              'Find spots nearby',
            ],
            'Open now',
          ]
        : [
            if (selected!.isService) ...[
              'Pricing',
              'Service areas',
            ] else
              'Opening hours',
            'Payments',
            'Reviews',
            if (!selected!.mobileOnly) 'Where is it?',
            'Contact',
            if (selected!.hasContact) 'Ask if they’re open',
            if (!selected!.mobileOnly) 'Get directions',
          ];
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 18),
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: CircleAvatar(
            backgroundColor: pine,
            radius: 25,
            child: _ShopIcon.assistant(),
          ),
        ),
        space,
        Text(
          widget.owner
              ? 'How can I help with your listing?'
              : selected == null
              ? 'What would you like to find?'
              : 'What would you like to know?',
          style: display(30),
        ),
        const SizedBox(height: 8),
        Text(
          widget.owner
              ? 'Ask about your listing, recent reviews or activity.'
              : selected == null
              ? localSearch
                    ? 'Search places and services in the directory.'
                    : 'I can compare places and services, check prices and help narrow your choices.'
              : 'Ask about this spot’s details and reviews.',
        ),
        space,
        if (localSearch || d.api.available)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final prompt in prompts)
                ActionChip(
                  label: Text(
                    prompt,
                    style: strong.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      fontVariations: const [FontVariation('wght', 600)],
                    ),
                  ),
                  onPressed: () => ask(prompt),
                  backgroundColor: scheme.surface,
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: .55),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget exchange(String question, ChatTurn? turn) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      key: turn == null ? null : ObjectKey(turn),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.min(520, MediaQuery.sizeOf(context).width * .82),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(6),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                vertical: 11,
                horizontal: 16,
              ),
              child: Text(
                question,
                style: strong.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w600,
                  fontVariations: const [FontVariation('wght', 600)],
                  height: 1.35,
                ),
              ),
            ),
          ),
        ),
        if (turn != null) turnActions(turn),
        space,
        if (turn == null)
          _ThinkingPanel(activity)
        else
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 13,
                      backgroundColor: pine,
                      child: _ShopIcon.assistant(size: 14),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.owner || widget.spot != null
                            ? t(d, 'shopAssistant')
                            : 'Ethio-spots AI',
                        style: strong.copyWith(
                          fontSize: 13,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (turn.activity.isNotEmpty)
                  _ToolHistory(turn.activity, key: ObjectKey(turn)),
                SelectableText(
                  turn.answer,
                  style: const TextStyle(height: 1.5),
                ),
                for (final s in turn.matches.where((s) => s.live)) ...[
                  const Divider(height: 24),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox.square(
                        dimension: 44,
                        child: SpotImage(s),
                      ),
                    ),
                    title: Text(s.name, style: strong),
                    subtitle: Text(
                      [
                        s.category,
                        s.locationLabel,
                        if (s.isService) serviceModeLabel(d, s.serviceMode),
                        if (s.priceLabel.isNotEmpty) servicePrice(d, s),
                        if (turn.distances[s.id] case final km?)
                          '${km.toStringAsFixed(2)} km',
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      d.view(s);
                      open(context, Details(d, s));
                    },
                  ),
                ],
                for (final entry in turn.directions.entries)
                  if (d.spots.contains(entry.key) &&
                      (entry.key.live ||
                          widget.owner && selected == entry.key) &&
                      (entry.value == null ||
                          entry.value!.live && d.spots.contains(entry.value)))
                    ShopDirections(
                      key: ValueKey((turn, entry.key)),
                      shop: entry.key,
                      from: entry.value,
                      origin: origin,
                      onPick: (pin) => setState(() => origin = pin),
                    ),
                if (turn.ask case final ask?)
                  if (d.spots.contains(ask.shop) && ask.shop.live)
                    _AskShopCard(key: ObjectKey(ask), draft: ask),
                if (turn.needsPin)
                  FilledButton.tonalIcon(
                    onPressed: busy ? null : () => chooseOrigin(turn),
                    icon: const Icon(Icons.pin_drop_outlined),
                    label: const Text('Choose pin and retry'),
                  ),
                if (turn.proposal != null) ...[
                  space,
                  proposalButton(turn),
                ],
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = selected;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: pageAppBar(
        context,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: _ShopIcon.assistant(color: scheme.primary, size: 19),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  shop == null && !widget.owner
                      ? d.tr('AI chat', 'AI ውይይት', 'Haasawa AI')
                      : t(d, 'shopAssistant'),
                  style: display(23),
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (shop == null && !widget.owner && !localSearch)
            IconButton(
              tooltip: 'Choose starting point',
              style: origin == null
                  ? null
                  : IconButton.styleFrom(
                      backgroundColor: scheme.primary.withValues(alpha: .14),
                      foregroundColor: scheme.primary,
                    ),
              onPressed: busy ? null : () => chooseOrigin(),
              icon: Icon(
                origin == null ? Icons.pin_drop_outlined : Icons.pin_drop,
              ),
            ),
          IconButton(
            tooltip: 'Chat history',
            onPressed: busy ? null : openHistory,
            icon: const Icon(Icons.history_rounded),
          ),
          if (turns.isNotEmpty)
            IconButton(
              tooltip: 'New chat',
              onPressed: busy ? null : clear,
              icon: const Icon(Icons.add_comment_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: wideScreen(context) ? 860.0 : 680.0,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (shop != null) scope(shop),
                  if (origin != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InputChip(
                        label: const Text('Starting point'),
                        onPressed: busy ? null : () => chooseOrigin(),
                        onDeleted: busy
                            ? null
                            : () => setState(() => origin = null),
                      ),
                    ),
                  Expanded(
                    child: turns.isEmpty && !busy
                        ? welcome()
                        : Scrollbar(
                            controller: scroll,
                            thumbVisibility: true,
                            interactive: true,
                            thickness: 7,
                            radius: const Radius.circular(8),
                            child: ListView.builder(
                              controller: scroll,
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.fromLTRB(0, 14, 16, 14),
                              itemCount: turns.length + (adding ? 1 : 0),
                              findChildIndexCallback: (key) {
                                if (key is! ObjectKey) return null;
                                final index = turns.indexOf(
                                  key.value as ChatTurn,
                                );
                                if (index < 0 || turns[index] == replacing) {
                                  return null;
                                }
                                return index;
                              },
                              itemBuilder: (context, i) {
                                if (adding && i == turns.length) {
                                  return exchange(pending!, null);
                                }
                                final turn = turns[i];
                                if (turn == replacing) {
                                  return exchange(pending!, null);
                                }
                                return exchange(turn.question, turn);
                              },
                            ),
                          ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer.withValues(alpha: .5),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 20,
                              color: scheme.error,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                error!,
                                style: strong.copyWith(
                                  color: scheme.onErrorContainer,
                                  fontWeight: FontWeight.w500,
                                  fontVariations: const [
                                    FontVariation('wght', 500),
                                  ],
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (failed case final retry?)
                              TextButton(
                                onPressed: () => ask(
                                  retry.question,
                                  replace: retry.replace,
                                ),
                                child: const Text('Retry'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          onChanged: (_) {
                            if (failed != null) {
                              setState(() {
                                failed = null;
                                error = null;
                              });
                            }
                          },
                          enabled: !busy,
                          maxLength: 1500,
                          maxLines: 3,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: ask,
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: shop == null && !widget.owner
                                ? 'Find a spot…'
                                : 'Ask a question…',
                          ),
                        ),
                      ),
                      gutter,
                      IconButton.filled(
                        tooltip: 'Send',
                        onPressed: busy ? null : () => ask(input.text),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      localSearch
                          ? 'Local directory search'
                          : 'Check important details with the listing owner.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11.5,
                      ),
                    ),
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

class _AskShopCard extends StatefulWidget {
  const _AskShopCard({super.key, required this.draft});
  final AskShop draft;

  @override
  State<_AskShopCard> createState() => _AskShopCardState();
}

class _AskShopCardState extends State<_AskShopCard> {
  late String draftText = widget.draft.message;

  Future<void> edit() async {
    var value = draftText;
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ask ${widget.draft.shop.name}'),
        scrollable: true,
        content: TextFormField(
          initialValue: draftText,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          maxLength: 500,
          onChanged: (s) => value = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (!mounted || text == null) return;
    setState(() {
      draftText = text;
      widget.draft.message = text;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shop = widget.draft.shop;
    final telegram = telegramMessageUri(shop, draftText);
    final whatsApp = whatsAppMessageUri(shop, draftText);
    if (telegram == null && whatsApp == null && shop.phone.isEmpty) {
      return const SizedBox.shrink();
    }
    final prefill = telegram != null || whatsApp != null;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 14),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.primary.withValues(alpha: .22)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.question_answer_outlined,
                  size: 18,
                  color: scheme.primary,
                ),
                gutter,
                Expanded(
                  child: Text(
                    'Message to ${shop.name}',
                    style: strong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Edit question',
                  onPressed: edit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  color: scheme.onSurfaceVariant,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Copy question',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: draftText));
                    if (context.mounted) message(context, 'Message copied.');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  color: scheme.onSurfaceVariant,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(
                  draftText,
                  style: const TextStyle(height: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (telegram != null)
                    FilledButton.tonalIcon(
                      onPressed: () => launchUri(context, telegram),
                      icon: const Icon(Icons.send_rounded, size: 17),
                      label: const Text('Telegram'),
                    ),
                  if (whatsApp != null)
                    FilledButton.tonalIcon(
                      onPressed: () => launchUri(context, whatsApp),
                      icon: const Icon(Icons.chat_rounded, size: 17),
                      label: const Text('WhatsApp'),
                    ),
                  if (shop.phone.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => launchUri(
                        context,
                        Uri.parse('tel:+251${shop.phone}'),
                      ),
                      icon: const Icon(Icons.call_rounded, size: 17),
                      label: const Text('Call'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                prefill
                    ? 'Opens the chat with your message ready — press send there.'
                    : 'Call the shop and ask your question.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String chatTimeLabel(int milliseconds) {
  final time = DateTime.fromMillisecondsSinceEpoch(milliseconds);
  final now = DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final clock = '${two(time.hour)}:${two(time.minute)}';
  if (time.year == now.year &&
      time.month == now.month &&
      time.day == now.day) {
    return 'Today $clock';
  }
  return '${time.year}-${two(time.month)}-${two(time.day)} $clock';
}

class _ChatHistorySheet extends StatefulWidget {
  const _ChatHistorySheet({
    required this.d,
    required this.scope,
    required this.shopId,
    required this.activeId,
    required this.onDeleteActive,
  });

  final Directory d;
  final String scope;
  final String? shopId;
  final String activeId;
  final VoidCallback onDeleteActive;

  @override
  State<_ChatHistorySheet> createState() => _ChatHistorySheetState();
}

class _ChatHistorySheetState extends State<_ChatHistorySheet> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final history = widget.d.chatsFor(widget.scope, widget.shopId);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Chat history', style: display(24)),
            ),
            if (history.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Text('No previous chats yet.'),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final item = history[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        selected: item.id == widget.activeId,
                        selectedTileColor: scheme.primary.withValues(
                          alpha: .1,
                        ),
                        contentPadding: const EdgeInsets.only(
                          left: 12,
                          right: 4,
                        ),
                        leading: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 17,
                            color: scheme.primary,
                          ),
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: strong,
                        ),
                        subtitle: Text(
                          '${item.turns.length} '
                          '${item.turns.length == 1 ? 'exchange' : 'exchanges'}'
                          ' · ${chatTimeLabel(item.updatedAt)}',
                          style: strong.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            fontVariations: const [FontVariation('wght', 500)],
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'Delete chat',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final active = item.id == widget.activeId;
                            await widget.d.deleteChat(item);
                            if (!mounted) return;
                            if (active) widget.onDeleteActive();
                            setState(() {});
                          },
                        ),
                        onTap: () => Navigator.pop(context, item),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
