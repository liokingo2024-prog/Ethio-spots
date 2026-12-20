part of 'main.dart';

String aiSettingsTitle(Directory d) =>
    d.tr('AI settings', 'የAI ቅንብሮች', 'Qindaa’ina AI');

class AiSettings extends StatefulWidget {
  const AiSettings(this.d, {super.key});
  final Directory d;

  @override
  State<AiSettings> createState() => _AiSettingsState();
}

class _AiSettingsState extends State<AiSettings> {
  late final current = widget.d.connection;
  late AiProvider provider = current?.provider ?? AiProvider.gemini;
  final secret = TextEditingController();
  late final model = TextEditingController(
    text: current?.model ?? provider.defaultModel,
  );
  late final endpoint = TextEditingController(
    text: current?.provider == AiProvider.firebase
        ? current!.endpoint.toString()
        : '',
  );
  bool busy = false;
  String? error;
  bool get firebase => provider == AiProvider.firebase;

  @override
  void dispose() {
    secret.dispose();
    model.dispose();
    endpoint.dispose();
    super.dispose();
  }

  Future<void> connect() async {
    FocusScope.of(context).unfocus();
    setState(() {
      error = null;
      busy = true;
    });
    try {
      final connection =
          !firebase && current?.provider == provider && secret.text.isEmpty
          ? current!.withModel(model.text)
          : AiConnection(
              provider: provider,
              model: model.text,
              key: secret.text,
              url: endpoint.text,
            );
      await widget.d.api.test(connection);
      if (!mounted) return;
      widget.d.configureAi(connection);
      Navigator.pop(context);
      message(context, '${provider.label} connected');
    } on AiError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(aiSettingsTitle(widget.d))),
      body: PageList([
        Text('Connect your AI', style: display(30)),
        space,
        const Text(
          'Use a provider for Explore chat, shop questions and listing drafts. Smart search always runs on this device.',
        ),
        space,
        DropdownButtonFormField<AiProvider>(
          initialValue: provider,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Provider'),
          items: [
            for (final option in AiProvider.values)
              DropdownMenuItem(value: option, child: Text(option.label)),
          ],
          onChanged: busy
              ? null
              : (next) {
                  if (next == null || next == provider) return;
                  setState(() {
                    provider = next;
                    secret.clear();
                    model.text = current?.provider == next
                        ? current!.model
                        : next.defaultModel;
                    error = null;
                  });
                },
        ),
        space,
        if (firebase) ...[
          TextField(
            controller: endpoint,
            enabled: !busy,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Firebase HTTPS function URL',
              hintText: 'https://…cloudfunctions.net/shopAI',
            ),
          ),
          space,
          const Text(
            'Use a trusted HTTPS function that keeps your provider key on the server. The app sends no API key to this URL.',
          ),
        ] else ...[
          TextField(
            controller: secret,
            enabled: !busy,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              labelText: 'Test API key',
              hintText: current?.provider == provider
                  ? 'Leave blank to reuse this session’s key'
                  : 'Paste your ${provider.label} key',
              prefixIcon: const Icon(Icons.key_outlined),
            ),
          ),
          space,
          TextField(
            controller: model,
            enabled: !busy,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Model ID'),
          ),
          space,
          const Text(
            'Use a temporary key on a trusted device. It stays in memory until you disconnect, sign out or restart the app.',
          ),
        ],
        space,
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What gets shared',
                style: strong.copyWith(color: scheme.primary),
              ),
              const SizedBox(height: 6),
              const Text(
                'Chat sends your messages and relevant listings with review excerpts. Studio includes the selected shop’s activity. Drafts send your notes and form details.',
              ),
            ],
          ),
        ),
        if (error != null) ...[
          Text(error!, style: TextStyle(color: scheme.error)),
          space,
        ],
        FilledButton.icon(
          onPressed: busy ? null : connect,
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.bolt),
          label: Text(busy ? 'Testing connection…' : 'Test and connect'),
        ),
        const SizedBox(height: 8),
        const Text(
          'The test makes one small API request without shop data. Provider charges may apply.',
          textAlign: TextAlign.center,
        ),
        if (current != null) ...[
          space,
          Text(
            'Current connection · ${current!.label}',
            textAlign: TextAlign.center,
          ),
          TextButton(
            onPressed: busy
                ? null
                : () {
                    widget.d.configureAi(null);
                    Navigator.pop(context);
                    message(context, 'AI disconnected');
                  },
            child: const Text('Disconnect'),
          ),
        ],
      ]),
    );
  }
}

class AiSetupPanel extends StatelessWidget {
  final VoidCallback onPressed;
  const AiSetupPanel(this.onPressed, {super.key});
  @override
  Widget build(BuildContext context) => Panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Connect an AI provider', style: strong),
        const SizedBox(height: 6),
        const Text(
          'Use a test key for this session or connect your Firebase function.',
        ),
        space,
        FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: const Icon(Icons.tune_rounded),
          label: const Text('Set up AI'),
        ),
      ],
    ),
  );
}
