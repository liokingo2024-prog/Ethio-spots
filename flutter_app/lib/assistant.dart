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
  final turns = <ChatTurn>[];
  Directory get d => widget.d;
  late Spot? selected = widget.owner
      ? (d.shops.contains(widget.spot) ? widget.spot : d.shops.firstOrNull)
      : widget.spot;
  String? pending, error;
  ChatTurn? replacing;
  final activity = <ToolActivity>[];
  bool get localSearch =>
      !widget.owner && selected == null && d.connection == null;
  bool get busy => pending != null;
  bool get adding => busy && replacing == null;

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void clear() {
    setState(() {
      turns.clear();
      origin = null;
      failed = null;
      applied.clear();
      input.clear();
      error = null;
    });
  }

  Future<void> settings() async {
    final before = d.connection;
    await open(context, AiSettings(d));
    if (!mounted) return;
    setState(() {
      if (before != d.connection) {
        turns.clear();
        applied.clear();
      }
      failed = null;
      error = null;
    });
  }

  MapPoint? origin;
  final applied = <ChatProposal>{};
  ({String question, ChatTurn? replace})? failed;

  Future<void> ask(String text, {ChatTurn? replace}) async {
    final question = text.trim();
    if (busy || question.isEmpty) return;
    if (d.connection == null && !localSearch) {
      input.text = question;
      await settings();
      return;
    }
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
    if (scroll.hasClients && replace == null) scroll.jumpTo(0);
    try {
      final turn = await d.assistant.chat(
        question,
        shop: selected,
        owner: widget.owner,
        origin: origin,
        history: history,
        onActivity: (step) {
          if (mounted) setState(() => activity.add(step));
        },
      );
      if (mounted) {
        setState(() {
          if (replace == null) {
            turns.add(turn);
          } else {
            applied.remove(replace.proposal);
            turns[index] = turn;
          }
        });
      }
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
      applied.remove(turn.proposal);
      error = null;
      failed = null;
    });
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

  Future<void> review(ChatProposal action) async {
    if (!widget.owner || applied.contains(action)) return;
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
          clear();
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
        action.review.reply = reply;
        d.persist();
    }
    setState(() => applied.add(action));
  }

  Widget proposalButton(ChatProposal action) {
    final isReply = action is ReplyProposal;
    if (applied.contains(action)) {
      return Text(isReply ? 'Reply posted' : 'Listing saved', style: strong);
    }
    return FilledButton.tonalIcon(
      onPressed: busy ? null : () => review(action),
      icon: Icon(isReply ? Icons.reply : Icons.storefront_outlined),
      label: Text(switch (action) {
        ReplyProposal() => 'Review reply',
        ShopProposal(original: null) => 'Review new shop',
        ShopProposal() => 'Review changes',
      }),
    );
  }

  Widget turnActions(ChatTurn turn) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      IconButton(
        tooltip: 'Edit message',
        onPressed: busy ? null : () => editTurn(turn),
        icon: const Icon(Icons.edit_outlined, size: 19),
      ),
      IconButton(
        tooltip: 'Retry response',
        onPressed: busy ? null : () => ask(turn.question, replace: turn),
        icon: const Icon(Icons.refresh, size: 21),
      ),
      IconButton(
        tooltip: 'Delete exchange',
        onPressed: busy ? null : () => deleteTurn(turn),
        icon: const Icon(Icons.delete_outline, size: 20),
      ),
    ],
  );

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
              ? 'Ask about your listing, recent reviews or activity on this device.'
              : selected == null
              ? localSearch
                    ? 'Search places and services on this device. Connect AI for conversation and follow-ups.'
                    : 'I can compare places and services, check prices and help narrow your choices.'
              : 'Ask about this spot’s details and reviews.',
        ),
        space,
        if (localSearch || d.connection != null)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final prompt in prompts)
                ActionChip(label: Text(prompt), onPressed: () => ask(prompt)),
            ],
          ),
        if (d.connection == null) ...[space, AiSetupPanel(settings)],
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
          child: Container(
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Text(question, style: TextStyle(color: scheme.onPrimary)),
          ),
        ),
        space,
        if (turn == null)
          _ThinkingPanel(activity)
        else
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                      d.views[s.id] = (d.views[s.id] ?? 0) + 1;
                      d.persist();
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
                if (turn.needsPin)
                  FilledButton.tonalIcon(
                    onPressed: busy ? null : () => chooseOrigin(turn),
                    icon: const Icon(Icons.pin_drop_outlined),
                    label: const Text('Choose pin and retry'),
                  ),
                if (turn.proposal case final proposal?) ...[
                  space,
                  proposalButton(proposal),
                ],
                turnActions(turn),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = selected;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            _ShopIcon.assistant(
              color: Theme.of(context).colorScheme.primary,
              size: 22,
            ),
            gutter,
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
              onPressed: busy ? null : () => chooseOrigin(),
              icon: Icon(
                origin == null ? Icons.pin_drop_outlined : Icons.pin_drop,
              ),
            ),
          if (turns.isNotEmpty)
            IconButton(
              tooltip: 'New chat',
              onPressed: busy ? null : clear,
              icon: const Icon(Icons.add_comment_outlined),
            ),
          IconButton(
            tooltip: aiSettingsTitle(d),
            onPressed: busy ? null : settings,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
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
                        : ListView.builder(
                            controller: scroll,
                            reverse: true,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            itemCount: turns.length + (adding ? 1 : 0),
                            // Keep a loaded route with its exchange when new
                            // questions shift the reverse list by one row.
                            findChildIndexCallback: (key) {
                              if (key is! ObjectKey) return null;
                              final index = turns.indexOf(
                                key.value as ChatTurn,
                              );
                              if (index < 0 || turns[index] == replacing) {
                                return null;
                              }
                              return turns.length -
                                  1 -
                                  index +
                                  (adding ? 1 : 0);
                            },
                            itemBuilder: (context, i) {
                              if (adding && i == 0) {
                                return exchange(pending!, null);
                              }
                              final turn =
                                  turns[turns.length -
                                      1 -
                                      i +
                                      (adding ? 1 : 0)];
                              if (turn == replacing) {
                                return exchange(pending!, null);
                              }
                              return exchange(turn.question, turn);
                            },
                          ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                          if (failed case final retry?)
                            TextButton(
                              onPressed: () =>
                                  ask(retry.question, replace: retry.replace),
                              child: const Text('Retry'),
                            ),
                        ],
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
                      d.connection == null
                          ? localSearch
                                ? 'Local directory search'
                                : 'Connect a provider to chat'
                          : '${d.connection!.provider.label} · Check important details with the shop',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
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
