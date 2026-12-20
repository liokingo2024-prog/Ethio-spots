part of 'main.dart';

class DraftPage extends StatefulWidget {
  final Directory d;
  final ListingDraft existing;
  const DraftPage(this.d, this.existing, {super.key});

  @override
  State<DraftPage> createState() => _DraftPageState();
}

class _DraftPageState extends State<DraftPage> {
  String notes = '';
  ListingDraft? proposal;
  bool busy = false;
  String? error;

  Future<void> settings() async {
    final before = widget.d.connection;
    await open(context, AiSettings(widget.d));
    if (!mounted) return;
    setState(() {
      if (before != widget.d.connection) proposal = null;
      error = null;
    });
  }

  Future<void> generate() async {
    if (busy || notes.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
      proposal = null;
    });
    try {
      final result = await widget.d.assistant.draft(
        notes.trim(),
        widget.existing,
      );
      if (mounted) setState(() => proposal = result);
    } on AiError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = proposal;
    final fields =
        draft == null
              ? <String, String>{}
              : {
                  'Shop name': draft.name,
                  'Category': draft.category,
                  'Description': draft.description,
                  'Address or landmark': draft.area,
                  if (draft.phone.isNotEmpty) 'Phone': '+251 ${draft.phone}',
                  if (draft.payments != null)
                    'Payments': draft.payments!.isEmpty
                        ? 'Select payment methods in the form'
                        : draft.payments!.join(', '),
                }
          ..removeWhere((key, value) => value.isEmpty);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Draft with AI'),
        actions: [
          IconButton(
            tooltip: aiSettingsTitle(widget.d),
            onPressed: busy ? null : settings,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: PageList([
        Text('Describe your shop', style: display(30)),
        space,
        const Text(
          'Start with the name and area, then add what you offer. Include payments and a phone number if you like.',
        ),
        space,
        TextField(
          enabled: !busy,
          maxLength: 1500,
          minLines: 4,
          maxLines: 7,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText:
                'Mimi Coffee in Bole, serving espresso and fresh pastries. We accept Telebirr and cash.',
          ),
          onChanged: (value) => setState(() {
            notes = value;
            proposal = null;
            error = null;
          }),
        ),
        if (widget.d.connection == null)
          AiSetupPanel(settings)
        else ...[
          FilledButton.tonalIcon(
            onPressed: busy || notes.trim().isEmpty ? null : generate,
            icon: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_rounded),
            label: Text(
              busy
                  ? 'Drafting…'
                  : draft == null
                  ? 'Generate draft'
                  : 'Generate again',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your notes and form details will be sent to ${widget.d.connection!.provider.label}.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        if (error != null) ...[
          space,
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (draft != null && fields.isNotEmpty) ...[
          space,
          Text('Review your draft', style: display(24)),
          const SizedBox(height: 8),
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in fields.entries) ...[
                  Text(
                    entry.key,
                    style: strong.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  Text(entry.value),
                  if (entry.key != fields.keys.last) space,
                ],
              ],
            ),
          ),
          const Text(
            'Your entries are kept. You can edit everything in the form before saving. Check the hours, payments and map pin.',
          ),
          space,
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, draft),
            icon: const Icon(Icons.check),
            label: const Text('Apply draft'),
          ),
        ],
      ]),
    );
  }
}

class DraftButton extends StatelessWidget {
  final Directory d;
  final VoidCallback onPressed;
  const DraftButton(this.d, this.onPressed, {super.key});

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: onPressed,
    icon: const Icon(Icons.auto_awesome_rounded, size: 20),
    label: Text(d.tr('Draft with AI', 'በAI ያዘጋጁ', 'AI waliin qopheessi')),
  );
}
