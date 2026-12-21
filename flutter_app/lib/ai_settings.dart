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
  late final baseUrl = TextEditingController(
    text: current?.server?.baseUrl ?? OpenAiServer.defaultUrl,
  );
  bool connecting = false;
  bool fetching = false;
  bool get busy => connecting || fetching;
  bool get compatible => provider == AiProvider.openAI;
  bool get canReuse =>
      current?.provider == provider &&
      (!compatible || current?.server?.baseUrl == baseUrl.text.trim());
  List<String> models = const [];
  String? modelError;
  String? error;
  bool get firebase => provider == AiProvider.firebase;

  @override
  void dispose() {
    secret.dispose();
    model.dispose();
    endpoint.dispose();
    baseUrl.dispose();
    super.dispose();
  }

  OpenAiServer get server => canReuse && secret.text.isEmpty
      ? current!.server!
      : OpenAiServer(baseUrl.text, secret.text);

  void invalidateModels() {
    models = const [];
    modelError = null;
    error = null;
  }

  Future<void> pickModel({bool refresh = false}) async {
    FocusScope.of(context).unfocus();
    if (refresh || models.isEmpty) {
      setState(() {
        fetching = true;
        invalidateModels();
      });
      try {
        final result = await widget.d.api.fetchModels(server);
        if (!mounted) return;
        models = result;
      } on AiError catch (e) {
        if (mounted) setState(() => modelError = e.message);
        return;
      } finally {
        if (mounted) setState(() => fetching = false);
      }
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ModelPicker(models, model.text),
    );
    if (selected != null && mounted) {
      setState(() {
        model.text = selected;
        error = null;
      });
    }
  }

  Future<void> connect() async {
    FocusScope.of(context).unfocus();
    setState(() {
      error = null;
      connecting = true;
    });
    try {
      final connection = compatible
          ? server.selectModel(model.text)
          : !firebase && canReuse && secret.text.isEmpty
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
      if (mounted) setState(() => connecting = false);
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
              if (widget.d.online
                  ? option != AiProvider.firebase
                  : option != AiProvider.supabase)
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
                    invalidateModels();
                  });
                },
        ),
        space,
        if (provider == AiProvider.supabase) ...[
          const Text(
            'Use the ethio-ai function with your signed-in account. Provider credentials stay on the server.',
          ),
        ] else if (firebase) ...[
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
          if (compatible) ...[
            TextField(
              controller: baseUrl,
              enabled: !busy,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://api.openai.com/v1',
                helperText:
                    'Include the API prefix, such as /v1. Changing the URL clears the typed key.',
                helperMaxLines: 3,
              ),
              onChanged: (_) => setState(() {
                secret.clear();
                invalidateModels();
              }),
            ),
            space,
          ],
          TextField(
            controller: secret,
            onChanged: (_) => setState(invalidateModels),
            enabled: !busy,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              labelText: 'Test API key',
              hintText: canReuse
                  ? 'Leave blank to reuse this session’s key'
                  : compatible
                  ? 'Key for this server'
                  : 'Paste your ${provider.label} key',
              prefixIcon: const Icon(Icons.key_outlined),
            ),
          ),
          if (compatible)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: TextButton.icon(
                    onPressed: busy ? null : () => pickModel(),
                    icon: fetching
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.list_alt_outlined),
                    label: Text(
                      fetching
                          ? 'Fetching models…'
                          : models.isEmpty
                          ? 'Fetch models'
                          : 'Choose model (${models.length})',
                    ),
                  ),
                ),
                if (models.isNotEmpty)
                  IconButton(
                    onPressed: busy ? null : () => pickModel(refresh: true),
                    tooltip: 'Refresh models',
                    icon: const Icon(Icons.refresh),
                  ),
              ],
            ),
          if (modelError != null)
            Text(
              '$modelError You can also enter a model ID manually.',
              style: TextStyle(color: scheme.error),
            ),
          if (!compatible || modelError != null) space,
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
                'Chat can send messages, listing details, review excerpts and distances. The shop assistant includes shop activity. Drafts send your notes and form details. Tool use can make additional API requests.',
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
          icon: connecting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.bolt),
          label: Text(connecting ? 'Testing connection…' : 'Test and connect'),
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

class _ModelPicker extends StatefulWidget {
  final List<String> models;
  final String selected;
  const _ModelPicker(this.models, this.selected);

  @override
  State<_ModelPicker> createState() => _ModelPickerState();
}

class _ModelPickerState extends State<_ModelPicker> {
  String filter = '';

  @override
  Widget build(BuildContext context) {
    final visible = widget.models
        .where((id) => id.toLowerCase().contains(filter))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Choose a model', style: display(24))),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search models',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      setState(() => filter = value.trim().toLowerCase()),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: visible.isEmpty
                      ? const Center(child: Text('No matching models'))
                      : ListView.builder(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: visible.length,
                          itemBuilder: (context, index) {
                            final id = visible[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(id),
                              trailing: id == widget.selected
                                  ? const Icon(Icons.check)
                                  : null,
                              onTap: () => Navigator.pop(context, id),
                            );
                          },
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
          'Connect a server function or use a test key for this session.',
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
