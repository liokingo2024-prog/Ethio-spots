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
  late Spot? selected = widget.owner ? d.shops.firstOrNull : widget.spot;
  String? pending, error;
  bool get busy => pending != null;

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void clear() {
    setState(() {
      turns.clear();
      input.clear();
      error = null;
    });
  }

  Future<void> settings() async {
    final before = d.connection;
    await open(context, AiSettings(d));
    if (!mounted) return;
    setState(() {
      if (before != d.connection) turns.clear();
      error = null;
    });
  }

  Future<void> ask(String text) async {
    final question = text.trim();
    if (busy || question.isEmpty) return;
    if (d.connection == null) {
      input.text = question;
      await settings();
      return;
    }
    setState(() {
      pending = question;
      error = null;
      input.clear();
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    try {
      final turn = await d.assistant.chat(
        question,
        shop: selected,
        owner: widget.owner,
        history: turns,
      );
      if (mounted) setState(() => turns.add(turn));
    } on AiError catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.message;
        input.text = question;
      });
    } finally {
      if (mounted) setState(() => pending = null);
    }
  }

  Widget scope(Spot shop) {
    if (widget.owner) {
      return DropdownButtonFormField<Spot>(
        initialValue: shop,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Your shop'),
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
      subtitle: Text(shop.area, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }

  Widget welcome() {
    final prompts = widget.owner
        ? ['Improve my listing', 'Summarize my reviews', 'Show my views']
        : selected == null
        ? [
            'Quiet coffee in Bole',
            'An outdoor walk',
            'Dinner with live music',
            'Open now',
          ]
        : ['Opening hours', 'Payments', 'Reviews', 'Where is it?', 'Contact'];
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 18),
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: CircleAvatar(
            backgroundColor: pine,
            radius: 25,
            child: Icon(Icons.auto_awesome, color: gold),
          ),
        ),
        space,
        Text(
          widget.owner
              ? 'How can I help your shop?'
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
              ? 'Tell me what you have in mind. I can compare places, check hours and help narrow your choices.'
              : 'Ask about this spot’s details and reviews.',
        ),
        space,
        if (d.connection == null)
          AiSetupPanel(settings)
        else
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final prompt in prompts)
                ActionChip(label: Text(prompt), onPressed: () => ask(prompt)),
            ],
          ),
      ],
    );
  }

  Widget exchange(String question, ChatTurn? turn) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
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
          const Panel(
            Row(
              children: [
                SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                gutter,
                Text('Checking listings…'),
              ],
            ),
          )
        else
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                    subtitle: Text('${s.category} · ${s.area}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      d.views[s.id] = (d.views[s.id] ?? 0) + 1;
                      d.persist();
                      open(context, Details(d, s));
                    },
                  ),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          shop == null
              ? d.tr('AI chat', 'AI ውይይት', 'Haasawa AI')
              : d.tr('Shop assistant', 'የሱቅ ረዳት', 'Gargaaraa suuqii'),
        ),
        actions: [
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
                  Expanded(
                    child: turns.isEmpty && !busy
                        ? welcome()
                        : ListView.builder(
                            controller: scroll,
                            reverse: true,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            itemCount: turns.length + (busy ? 1 : 0),
                            itemBuilder: (context, i) {
                              if (busy && i == 0) {
                                return exchange(pending!, null);
                              }
                              final turn =
                                  turns[turns.length - 1 - i + (busy ? 1 : 0)];
                              return exchange(turn.question, turn);
                            },
                          ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          enabled: !busy,
                          maxLength: 1500,
                          maxLines: 3,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: ask,
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: shop == null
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
                          ? 'Connect a provider to chat'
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
