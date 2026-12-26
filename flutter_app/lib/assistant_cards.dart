part of 'main.dart';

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
