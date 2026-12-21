part of 'main.dart';

Future<String?> pickPhoto(BuildContext context) async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 960,
      maxHeight: 960,
      imageQuality: 78,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (!context.mounted) return null;
    if (bytes.length > 600000) {
      message(context, 'Choose a smaller image (under 600 KB).');
      return null;
    }
    return base64Encode(bytes);
  } on PlatformException {
    if (context.mounted) message(context, 'Could not open your gallery.');
    return null;
  }
}

class Studio extends StatelessWidget {
  final Directory d;
  const Studio(this.d, {super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final views = d.shops.fold(0, (n, s) => n + (d.views[s.id] ?? 0));
    final saved = d.shops.where((s) => d.saved.contains(s.id)).length;
    final ratings = d.inbox.map((r) => r.rating);
    return PageList([
      space,
      Text(
        d.tr('Shop studio', 'የሱቅ አስተዳደር', 'Bulchiinsa suuqii'),
        style: display(34),
      ),
      space,
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: pine,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ON THIS DEVICE', style: label.copyWith(color: gold)),
            space,
            Row(
              children: [
                for (final entry in {
                  'Views': '$views',
                  'Saved': '$saved',
                  'Avg rating': ratings.isEmpty
                      ? '—'
                      : (ratings.reduce((a, b) => a + b) / ratings.length)
                            .toStringAsFixed(1),
                }.entries)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.value,
                          style: display(30).copyWith(color: paper),
                        ),
                        Text(
                          entry.key,
                          style: strong.copyWith(color: paper, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      space,
      Panel(
        Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.auto_awesome_rounded),
              title: Text(
                d.tr('Shop assistant', 'የሱቅ ረዳት', 'Gargaaraa suuqii'),
                style: strong,
              ),
              subtitle: const Text('Listing tips, views and reviews'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, ShopAssistant(d, owner: true)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Dashboard', style: strong),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, Dashboard(d)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Shop management', style: strong),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, ManageShops(d)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.rate_review_outlined),
              title: const Text('Review management', style: strong),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, ReviewsAdmin(d)),
            ),
          ],
        ),
      ),
      Panel(
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.forum_outlined),
          title: const Text('Review inbox', style: strong),
          subtitle: Text(
            '${d.inbox.where((r) => r.reply.isEmpty).length} awaiting a reply',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => open(context, Inbox(d)),
        ),
      ),
      Row(
        children: [
          Expanded(child: Text('Your shops', style: display(23))),
          TextButton.icon(
            onPressed: () => open(context, Editor(d)),
            icon: const Icon(Icons.add),
            label: const Text('Add shop'),
          ),
        ],
      ),
      space,
      for (final s in d.shops)
        Panel(
          Column(
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox.square(dimension: 60, child: SpotImage(s)),
                  ),
                  gutter,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: strong),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (s.live ? scheme.primary : gold)
                                    .withValues(alpha: .2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                s.live ? 'Live' : 'Pending',
                                style: strong.copyWith(
                                  fontSize: 11,
                                  color: s.live
                                      ? scheme.primary
                                      : const Color(0xff9a6b00),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.area,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit ${s.name}',
                    onPressed: () => open(context, Editor(d, spot: s)),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.live ? 'Visible in Explore' : 'Hidden',
                  style: const TextStyle(fontSize: 14),
                ),
                value: s.live,
                onChanged: (v) {
                  s.live = v;
                  d.persist();
                },
              ),
            ],
          ),
        ),
    ]);
  }
}

class Inbox extends StatefulWidget {
  final Directory d;
  const Inbox(this.d, {super.key});
  @override
  State<Inbox> createState() => _InboxState();
}

class _InboxState extends State<Inbox> {
  String filter = 'All';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.d,
    builder: (context, _) {
      final reviews = widget.d.inbox.where(
        (r) => switch (filter) {
          'Positive' => r.rating >= 4,
          'Critical' => r.rating < 4,
          'Unanswered' => r.reply.isEmpty,
          _ => true,
        },
      );
      return Scaffold(
        appBar: AppBar(title: const Text('Review inbox')),
        body: PageList([
          Wrap(
            spacing: 6,
            children: [
              for (final f in ['All', 'Unanswered', 'Positive', 'Critical'])
                ChoiceChip(
                  label: Text(f),
                  selected: filter == f,
                  onSelected: (_) => setState(() => filter = f),
                ),
            ],
          ),
          space,
          if (reviews.isEmpty) const Text('No matching reviews.'),
          for (final r in reviews) ReviewCard(widget.d, r, owner: true),
        ]),
      );
    },
  );
}

class Editor extends StatefulWidget {
  final Directory d;
  final Spot? spot;
  final ListingDraft? proposal;
  const Editor(this.d, {this.spot, this.proposal, super.key});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  final form = GlobalKey<FormState>();
  late final old = widget.spot;
  late final draft = widget.proposal ?? const ListingDraft();
  late String category = draft.category.isNotEmpty
      ? draft.category
      : old?.category ?? categories.first;
  late String photo = old?.image ?? '';
  late double latitude = old?.latitude ?? 9.0192;
  late double longitude = old?.longitude ?? 38.7525;
  late List<String> hours = List.of(old?.hours ?? standardHours);
  late final Set<String> payments = {
    ...(draft.payments ?? old?.payments ?? ['Telebirr', 'CBE Birr', 'Cash']),
  };
  final fields = <String, TextEditingController>{};
  bool categoryChosen = false;
  bool paymentsChosen = false;

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> draftListing() async {
    final existing = ListingDraft(
      name: fields['Shop name']!.text,
      description: fields['Description']!.text,
      area: fields['Address or landmark']!.text,
      phone: fields['Phone']!.text,
      category: categoryChosen ? category : '',
      payments: paymentsChosen ? payments.toList() : null,
    );
    final draft = await open<ListingDraft>(
      context,
      DraftPage(widget.d, existing),
    );
    if (!mounted || draft == null) return;
    setState(() {
      fields['Shop name']!.text = draft.name;
      fields['Description']!.text = draft.description;
      fields['Address or landmark']!.text = draft.area;
      fields['Phone']!.text = draft.phone;
      if (draft.category.isNotEmpty) category = draft.category;
      if (draft.payments != null) {
        payments
          ..clear()
          ..addAll(draft.payments!);
      }
    });
  }

  Future<void> pick() async {
    final picked = await pickPhoto(context);
    if (picked != null && mounted) setState(() => photo = picked);
  }

  Widget field(
    String name,
    String? initial, {
    bool optional = false,
    int lines = 1,
    String? prefix,
    RegExp? pattern,
    String? error,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: TextFormField(
      controller: fields.putIfAbsent(
        name,
        () => TextEditingController(text: initial),
      ),
      decoration: InputDecoration(labelText: name, prefixText: prefix),
      maxLines: lines,
      keyboardType: keyboard,
      validator: (s) {
        final text = s?.trim() ?? '';
        if (text.isEmpty) {
          return optional ? null : 'Enter ${name.toLowerCase()}';
        }
        if (pattern != null && !pattern.hasMatch(text)) return error;
        return null;
      },
    ),
  );

  void submit() {
    if (!form.currentState!.validate()) return;
    final values = fields.map(
      (key, controller) => MapEntry(key, controller.text.trim()),
    );
    final d = widget.d;
    final s = Spot(
      old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      values['Shop name']!,
      category,
      values['Address or landmark']!,
      values['Description']!,
      switch (category) {
        'Coffee' => 0,
        'Culture' => 1,
        'Dining' => 2,
        'Shopping' => 3,
        _ => -1,
      },
      image: photo,
      landmark: old?.landmark ?? '',
      phone: values['Phone']!,
      telegram: cleanTelegram(values['Telegram (optional)']!),
      whatsapp: values['WhatsApp (optional)']!,
      hours: hours,
      payments: paymentOptions.where(payments.contains).toList(),
      latitude: latitude,
      longitude: longitude,
      ownerName: old != null && old!.ownerName.isNotEmpty
          ? old!.ownerName
          : (d.accountName.isNotEmpty ? d.accountName : 'Shop Owner Account'),
      owned: true,
      live: old?.live ?? true,
      stars: old?.stars ?? 0,
    );
    if (old == null) {
      d.spots.add(s);
    } else {
      if (!old!.owned || !d.spots.contains(old)) {
        message(context, 'This shop changed. Reopen it before saving.');
        return;
      }
      d.spots[d.spots.indexOf(old!)] = s;
    }
    d.persist();
    Navigator.pop(context, s);
    message(context, 'Shop saved on this device');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(old == null ? 'Add shop' : 'Edit shop')),
      body: Form(
        key: form,
        child: PageList([
          if (widget.proposal != null) ...[
            const Panel(
              Text(
                'Review the AI draft. Check the details, map pin and hours before saving.',
              ),
            ),
          ] else if (old == null) ...[
            DraftButton(widget.d, draftListing),
            space,
          ],
          if (photo.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.memory(
                base64Decode(photo),
                height: 160,
                fit: BoxFit.cover,
              ),
            ),
          OutlinedButton.icon(
            onPressed: pick,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: Text(photo.isEmpty ? 'Add photo' : 'Change photo'),
          ),
          space,
          field('Shop name', draft.name.isEmpty ? old?.name : draft.name),
          DropdownButtonFormField<String>(
            key: ValueKey(category),
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final c in categories)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (s) => setState(() {
              categoryChosen = true;
              category = s!;
            }),
          ),
          space,
          field(
            'Description',
            draft.description.isEmpty ? old?.about : draft.description,
            lines: 3,
          ),
          field(
            'Address or landmark',
            draft.area.isEmpty ? old?.area : draft.area,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Shop location', style: strong),
            subtitle: Text(
              '${latitude.toStringAsFixed(4)}°, ${longitude.toStringAsFixed(4)}°',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final picked = await open<MapPoint>(
                context,
                MapPickerPage(latitude: latitude, longitude: longitude),
              );
              if (picked != null && mounted) {
                setState(() {
                  latitude = picked.latitude;
                  longitude = picked.longitude;
                });
              }
            },
          ),
          space,
          field(
            'Phone',
            draft.phone.isEmpty ? old?.phone : draft.phone,
            optional: old != null && old!.phone.isEmpty,
            prefix: '+251 ',
            keyboard: TextInputType.phone,
            pattern: RegExp(r'^[79]\d{8}$'),
            error: 'Use 9 digits starting with 7 or 9',
          ),
          field(
            'Telegram (optional)',
            old?.telegram,
            optional: true,
            prefix: 't.me/',
            pattern: RegExp(r'^[a-zA-Z0-9_]+$'),
            error: 'Enter the username only',
          ),
          field(
            'WhatsApp (optional)',
            old?.whatsapp,
            optional: true,
            prefix: 'wa.me/',
            keyboard: TextInputType.phone,
            pattern: RegExp(r'^\d{9,15}$'),
            error: 'Include the country code, digits only',
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: const Text('Business hours'),
            subtitle: Text(
              '${hours.where((s) => s != 'Closed').length} days open',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final result = await open<List<String>>(context, Hours(hours));
              if (result != null && mounted) setState(() => hours = result);
            },
          ),
          const SizedBox(height: 8),
          Text('Accepted payments', style: strong.copyWith(fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final p in paymentOptions)
                FilterChip(
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                  selectedColor: scheme.primary,
                  labelStyle: strong.copyWith(
                    fontSize: 12,
                    color: payments.contains(p)
                        ? scheme.onPrimary
                        : scheme.onSurface,
                  ),
                  label: Text(p),
                  selected: payments.contains(p),
                  onSelected: (v) => setState(() {
                    paymentsChosen = true;
                    v ? payments.add(p) : payments.remove(p);
                  }),
                ),
            ],
          ),
          space,
          FilledButton(onPressed: submit, child: const Text('Save shop')),
        ]),
      ),
    );
  }
}

class Hours extends StatefulWidget {
  final List<String> hours;
  const Hours(this.hours, {super.key});
  @override
  State<Hours> createState() => _HoursState();
}

class _HoursState extends State<Hours> {
  late final times = List.of(widget.hours);
  Future<void> change(int day, int index) async {
    final parts = times[day].split('–');
    final initial = parts[index].split(':').map(int.parse).toList();
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.first, minute: initial.last),
    );
    if (!mounted || result == null) return;
    parts[index] =
        '${result.hour.toString().padLeft(2, '0')}:${result.minute.toString().padLeft(2, '0')}';
    if (parts.first == parts.last) {
      message(context, 'Choose distinct opening and closing times.');
      return;
    }
    setState(() => times[day] = parts.join('–'));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Business hours'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, times),
          child: const Text('Save'),
        ),
      ],
    ),
    body: PageList([
      for (int day = 0; day < 7; day++)
        Panel(
          Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(days[day], style: strong),
                value: times[day] != 'Closed',
                onChanged: (v) =>
                    setState(() => times[day] = v ? '08:00–20:00' : 'Closed'),
              ),
              if (times[day] != 'Closed')
                Row(
                  children: [
                    for (int i = 0; i < 2; i++)
                      Expanded(
                        child: TextButton(
                          onPressed: () => change(day, i),
                          child: Text(
                            '${i == 0 ? 'Open' : 'Close'}  ${times[day].split('–')[i]}',
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
    ]),
  );
}
