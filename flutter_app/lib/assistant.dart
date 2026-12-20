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
  final input = TextEditingController();
  final scroll = ScrollController();
  final turns = <({String question, String answer, List<Spot> matches})>[];
  Directory get d => widget.d;
  late Spot? selected = widget.owner ? d.shops.firstOrNull : widget.spot;

  @override
  void initState() {
    super.initState();
    if (widget.initial.trim().isNotEmpty) ask(widget.initial);
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void select(Spot? s) {
    setState(() {
      selected = s;
      turns.clear();
      input.clear();
    });
  }

  void ask(String text) {
    final question = text.trim();
    if (question.isEmpty) return;
    final shop = widget.owner
        ? selected
        : d.ai.mentionedShop(question) ?? selected;
    final matches = shop == null ? d.ai.search(question) : <Spot>[];
    final answer = shop != null
        ? d.ai.answer(shop, question, owner: widget.owner)
        : matches.isEmpty
        ? 'I couldn’t find a matching spot. Try another area or a shorter search.'
        : 'Choose a spot to ask about hours, payments or reviews.';
    setState(() {
      if (selected != shop) turns.clear();
      selected = shop;
      turns.add((question: question, answer: answer, matches: matches));
      input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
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
        onChanged: select,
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
      onTap: () {
        if (widget.spot == shop) {
          Navigator.pop(context);
        } else {
          d.views[shop.id] = (d.views[shop.id] ?? 0) + 1;
          d.persist();
          open(context, Details(d, shop));
        }
      },
      trailing: widget.spot == shop
          ? const Icon(Icons.chevron_right)
          : IconButton(
              tooltip: 'Search all spots',
              onPressed: () => select(null),
              icon: const Icon(Icons.close),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shop = selected;
    final prompts = shop == null
        ? [
            'Quiet coffee in Bole',
            'An outdoor walk',
            'Open now',
            'Lunch near Kazanchis',
          ]
        : [
            if (widget.owner) ...['Improve my listing', 'Show my views'],
            'Opening hours',
            'Payments',
            'Reviews',
            'Where is it?',
            'Contact',
          ];
    return Scaffold(
      appBar: AppBar(
        title: Text(d.tr('Shop assistant', 'የሱቅ ረዳት', 'Gargaaraa suuqii')),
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
                    child: ListView(
                      controller: scroll,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        if (turns.isEmpty) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: CircleAvatar(
                              backgroundColor: pine,
                              radius: 25,
                              child: const Icon(
                                Icons.auto_awesome,
                                color: gold,
                              ),
                            ),
                          ),
                          space,
                          Text(
                            widget.owner
                                ? 'How can I help your shop?'
                                : shop == null
                                ? 'What are you looking for?'
                                : 'What would you like to know?',
                            style: display(30),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.owner
                                ? 'Check your listing, find unanswered reviews or see how many views you have.'
                                : shop == null
                                ? 'Describe a place, neighborhood or payment method. I’ll look through the listings on this device.'
                                : 'I’ll answer using this listing and its reviews.',
                          ),
                          space,
                        ],
                        for (final turn in turns) ...[
                          Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16,
                              ),
                              child: Text(
                                turn.question,
                                style: TextStyle(color: scheme.onPrimary),
                              ),
                            ),
                          ),
                          space,
                          Panel(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SelectableText(
                                  turn.answer,
                                  style: const TextStyle(height: 1.5),
                                ),
                                for (final s in turn.matches.take(5))
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(s.name, style: strong),
                                    subtitle: Text('${s.category} · ${s.area}'),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => select(s),
                                  ),
                                if (turn.matches.length > 5)
                                  const Text(
                                    'Showing the first five. Add a neighborhood to narrow your search.',
                                  ),
                              ],
                            ),
                          ),
                        ],
                        if (turns.isEmpty ||
                            shop != null ||
                            turns.last.matches.isEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final prompt in prompts)
                                if (!turns.any((t) => t.question == prompt))
                                  ActionChip(
                                    label: Text(prompt),
                                    onPressed: () => ask(prompt),
                                  ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          textInputAction: TextInputAction.send,
                          onSubmitted: ask,
                          decoration: InputDecoration(
                            hintText: shop == null
                                ? 'Find a spot…'
                                : 'Ask a question…',
                          ),
                        ),
                      ),
                      gutter,
                      IconButton.filled(
                        tooltip: 'Send',
                        onPressed: () => ask(input.text),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      d.model == null
                          ? 'Keyword matching · On this device'
                          : 'On-device AI · Works best in English',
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
