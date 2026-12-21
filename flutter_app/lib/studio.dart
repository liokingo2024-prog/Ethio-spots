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

// Draw the two shop symbols directly so they also work with cached web icon fonts.
class _ShopIcon extends StatelessWidget {
  final bool chart;
  final Color color;
  final double size;

  const _ShopIcon.activity({this.color = gold, this.size = 25}) : chart = true;
  const _ShopIcon.assistant({this.color = gold, this.size = 25})
    : chart = false;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ShopSymbol(chart, color));
}

class _ShopSymbol extends CustomPainter {
  final bool chart;
  final Color color;
  const _ShopSymbol(this.chart, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()..color = color;
    if (chart) {
      for (final (x, top) in const [(2.0, 12.0), (9.5, 7.0), (17.0, 2.0)]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(x, top, x + 5, 22),
            const Radius.circular(1.8),
          ),
          paint,
        );
      }
      return;
    }

    void star(double x, double y, double radius) {
      final r = radius * .25;
      canvas.drawPath(
        Path()
          ..moveTo(x, y - radius)
          ..quadraticBezierTo(x + r, y - r, x + radius, y)
          ..quadraticBezierTo(x + r, y + r, x, y + radius)
          ..quadraticBezierTo(x - r, y + r, x - radius, y)
          ..quadraticBezierTo(x - r, y - r, x, y - radius)
          ..close(),
        paint,
      );
    }

    star(9.5, 13, 9.5);
    star(19, 5, 5);
    star(20.5, 19.5, 3.5);
  }

  @override
  bool shouldRepaint(_ShopSymbol old) =>
      old.chart != chart || old.color != color;
}

class MyShops extends StatefulWidget {
  final Directory d;
  const MyShops(this.d, {super.key});

  @override
  State<MyShops> createState() => _MyShopsState();
}

enum _Visibility { all, visible, hidden, missingPin }

class _MyShopsState extends State<MyShops> {
  final search = TextEditingController();
  var filter = _Visibility.all;
  Directory get d => widget.d;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void reset() {
    search.clear();
    setState(() => filter = _Visibility.all);
  }

  Future<void> edit([Spot? shop]) async {
    final result = await open<Spot>(context, Editor(d, spot: shop));
    if (result != null && mounted) reset();
  }

  Widget shortcut(
    String name,
    Widget icon,
    VoidCallback action, {
    int count = 0,
  }) => Expanded(
    child: InkWell(
      onTap: action,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 4),
        child: Column(
          children: [
            Badge.count(
              count: count,
              isLabelVisible: count > 0,
              backgroundColor: paper,
              textColor: pine,
              textStyle: strong.copyWith(fontSize: 11),
              child: icon,
            ),
            const SizedBox(height: 7),
            Text(
              name,
              textAlign: TextAlign.center,
              style: strong.copyWith(color: paper, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Locally created shops have timestamp IDs. Show the newest above the examples.
    final created = <Spot>[];
    final examples = <Spot>[];
    for (final shop in d.shops) {
      (int.tryParse(shop.id) == null ? examples : created).add(shop);
    }
    final shops = [...created.reversed, ...examples];
    final query = search.text.trim().toLowerCase();
    final results = shops.where((s) {
      final terms = [s.name, s.area, s.category];
      if (query.isNotEmpty &&
          !terms.any((v) => v.toLowerCase().contains(query))) {
        return false;
      }
      return switch (filter) {
        _Visibility.all => true,
        _Visibility.visible => s.live,
        _Visibility.hidden => !s.live,
        _Visibility.missingPin => !s.hasPin,
      };
    }).toList();
    final filters = {
      _Visibility.all: t(d, 'allShops'),
      _Visibility.visible: d.tr('Visible', 'የሚታዩ', 'Kan mul’atan'),
      _Visibility.hidden: d.tr('Hidden', 'የተደበቁ', 'Kan dhokatan'),
      _Visibility.missingPin: d.tr(
        'Missing map pin',
        'ካርታ ላይ ያልተለዩ',
        'Bakka kaartaa hin qabne',
      ),
    };
    final unanswered = d.inbox.where((r) => r.reply.isEmpty).length;
    const divider = SizedBox(
      height: 36,
      child: VerticalDivider(width: 1, color: Colors.white24),
    );
    return PageList([
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Text(
              t(d, 'myShops'),
              style: display(d.language == 2 ? 26 : 31),
            ),
          ),
          gutter,
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .45,
            ),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: () => edit(),
              icon: const Icon(Icons.add, size: 20),
              label: Text(t(d, 'addShop')),
            ),
          ),
        ],
      ),
      space,
      Material(
        color: pine,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            shortcut(
              t(d, 'reviews'),
              const Icon(Icons.forum_outlined, color: gold, size: 25),
              () => open(context, Inbox(d)),
              count: unanswered,
            ),
            divider,
            shortcut(
              t(d, 'activity'),
              const _ShopIcon.activity(),
              () => open(context, ShopActivity(d)),
            ),
            divider,
            shortcut(
              t(d, 'shopAssistant'),
              const _ShopIcon.assistant(),
              () => open(context, ShopAssistant(d, owner: true)),
            ),
          ],
        ),
      ),
      space,
      if (shops.isEmpty)
        Panel(
          Column(
            children: [
              const Icon(Icons.storefront_outlined, size: 42, color: gold),
              space,
              Text(
                d.tr(
                  'Add your first shop to get started.',
                  'ለመጀመር የመጀመሪያ ሱቅዎን ያክሉ።',
                  'Jalqabuuf suuqii keessan isa jalqabaa dabalaa.',
                ),
                style: strong,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        )
      else ...[
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: d.tr(
              'Search by name or area',
              'በስም ወይም በአካባቢ ይፈልጉ',
              'Maqaa ykn naannoodhaan barbaadi',
            ),
            hintStyle: TextStyle(
              fontVariations: const [FontVariation('wght', 500)],
              color: scheme.onSurfaceVariant,
              fontSize: 14,
            ),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: d.tr(
                      'Clear search',
                      'ፍለጋውን አጽዳ',
                      'Barbaacha haqi',
                    ),
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(search.clear),
                  ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                '${filters[filter]} (${results.length})',
                style: strong.copyWith(fontSize: 15),
              ),
            ),
            PopupMenuButton<_Visibility>(
              tooltip: d.tr('Filter shops', 'ሱቆችን አጣራ', 'Suuqota calali'),
              initialValue: filter,
              icon: Icon(Icons.tune_rounded, color: scheme.primary),
              onSelected: (value) => setState(() => filter = value),
              itemBuilder: (_) => [
                for (final entry in filters.entries)
                  CheckedPopupMenuItem(
                    value: entry.key,
                    checked: filter == entry.key,
                    child: Text(entry.value),
                  ),
              ],
            ),
          ],
        ),
        if (results.isEmpty)
          Panel(
            Column(
              children: [
                Text(
                  d.tr(
                    'No matching shops',
                    'የሚዛመድ ሱቅ የለም',
                    'Suuqiin walsimu hin jiru',
                  ),
                  style: strong,
                ),
                TextButton(
                  onPressed: reset,
                  child: Text(
                    d.tr(
                      'Show all shops',
                      'ሁሉንም ሱቆች አሳይ',
                      'Suuqota hunda agarsiisi',
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final shop in results)
          _ShopCard(d, shop, onEdit: () => edit(shop), key: ValueKey(shop.id)),
      ],
    ]);
  }
}

class _ShopCard extends StatelessWidget {
  final Directory d;
  final Spot shop;
  final VoidCallback onEdit;
  const _ShopCard(this.d, this.shop, {required this.onEdit, super.key});

  Future<void> delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(d.tr('Delete shop?', 'ሱቁ ይሰረዝ?', 'Suuqii haquu?')),
        content: Text(
          d.tr(
            'Remove ${shop.name} and all its reviews from this device? This cannot be undone.',
            '${shop.name} እና ሁሉም አስተያየቶቹ ከዚህ መሣሪያ ይሰረዙ? መልሶ ማግኘት አይቻልም።',
            '${shop.name} fi yaadawwan isaa hunda meeshaa kana irraa haquu? Deebisuu hin dandeessan.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t(d, 'cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(d.tr('Delete', 'ሰርዝ', 'Haqi')),
          ),
        ],
      ),
    );
    if (ok == true) d.deleteShop(shop);
  }

  Future<void> setPin(BuildContext context) async {
    final center = shop.pin ?? MapPoint.cityCenter;
    final point = await open<MapPoint>(
      context,
      MapPickerPage(
        title: t(d, 'shopLocation'),
        latitude: center.latitude,
        longitude: center.longitude,
      ),
    );
    if (point != null) d.setShopPin(shop, point);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final actions = [
      (
        Icon(Icons.visibility_outlined, color: scheme.primary, size: 20),
        d.tr('Preview listing', 'የሱቁን ገጽ ይመልከቱ', 'Fuula suuqii ilaali'),
        () => open(context, Details(d, shop)),
      ),
      (
        Icon(Icons.forum_outlined, color: scheme.primary, size: 20),
        t(d, 'reviews'),
        () => open(context, Inbox(d, shop: shop)),
      ),
      (
        Icon(Icons.pin_drop_outlined, color: scheme.primary, size: 20),
        shop.hasPin
            ? d.tr(
                'Move map pin',
                'የካርታ ምልክት አንቀሳቅስ',
                'Mallattoo kaartaa sochoosi',
              )
            : d.tr('Add map pin', 'የካርታ ምልክት ጨምር', 'Mallattoo kaartaa dabali'),
        () => setPin(context),
      ),
      (
        _ShopIcon.assistant(color: scheme.primary, size: 20),
        t(d, 'shopAssistant'),
        () => open(context, ShopAssistant(d, owner: true, spot: shop)),
      ),
      (
        Icon(Icons.delete_outline, color: scheme.error, size: 20),
        d.tr('Delete shop', 'ሱቅ ሰርዝ', 'Suuqii haqi'),
        () => delete(context),
      ),
    ];
    void toggle(bool value) {
      shop.live = value;
      d.persist();
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 4),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox.square(dimension: 60, child: SpotImage(shop)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shop.name, style: strong.copyWith(fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(
                      shop.area,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: d.tr(
                  'Manage ${shop.name}',
                  '${shop.name} ያስተዳድሩ',
                  '${shop.name} bulchi',
                ),
                icon: const Icon(Icons.more_horiz),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  for (final (icon, title, action) in actions)
                    PopupMenuItem(
                      value: action,
                      child: Row(
                        children: [
                          icon,
                          gutter,
                          Flexible(child: Text(title)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            endIndent: 8,
            color: scheme.outlineVariant.withValues(alpha: .5),
          ),
          Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: InkWell(
                    onTap: () => toggle(!shop.live),
                    child: Row(
                      children: [
                        Switch(value: shop.live, onChanged: toggle),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            shop.live
                                ? d.tr(
                                    'Visible in Explore',
                                    'በፍለጋ ላይ ይታያል',
                                    'Sakatta’i keessatti mul’ata',
                                  )
                                : d.tr('Hidden', 'የተደበቀ', 'Dhokateera'),
                            style: strong.copyWith(
                              fontSize: 12,
                              color: shop.live
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: Text(d.tr('Edit', 'አርትዕ', 'Gulaali'), style: strong),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
  late MapPoint? shopPin = old?.pin;
  MapPoint get mapCenter => shopPin ?? MapPoint.cityCenter;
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
    required String caption,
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
      decoration: InputDecoration(labelText: caption, prefixText: prefix),
      maxLines: lines,
      keyboardType: keyboard,
      validator: (s) {
        final text = s?.trim() ?? '';
        if (text.isEmpty) {
          return optional
              ? null
              : widget.d.tr(
                  'Enter ${name.toLowerCase()}',
                  'ይህን መስክ ይሙሉ',
                  'Dirree kana guutaa',
                );
        }
        if (pattern != null && !pattern.hasMatch(text)) return error;
        return null;
      },
    ),
  );

  void submit() {
    FocusScope.of(context).unfocus();
    final errors = form.currentState!.validateGranularly();
    if (errors.isNotEmpty) {
      Scrollable.ensureVisible(errors.first.context, alignment: .25);
      return;
    }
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
      latitude: shopPin?.latitude,
      longitude: shopPin?.longitude,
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
    message(
      context,
      d.tr(
        'Shop saved on this device',
        'ሱቁ በዚህ መሣሪያ ላይ ተቀምጧል',
        'Suuqiin meeshaa kana irratti kuufameera',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = widget.d;
    final openDays = hours.where((s) => s != 'Closed').length;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 14),
      child: Text(text, style: display(21)),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          old == null
              ? t(d, 'addShop')
              : d.tr('Edit shop', 'የሱቅ መረጃ አርትዕ', 'Suuqii gulaali'),
          style: strong,
        ),
      ),
      body: Form(
        key: form,
        child: Column(
          children: [
            Expanded(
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
                heading(d.tr('Shop details', 'የሱቅ መረጃ', 'Odeeffannoo suuqii')),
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
                  label: Text(
                    photo.isEmpty
                        ? d.tr('Add photo', 'ፎቶ ጨምር', 'Suuraa dabali')
                        : d.tr('Change photo', 'ፎቶ ቀይር', 'Suuraa jijjiiri'),
                  ),
                ),
                space,
                field(
                  'Shop name',
                  draft.name.isEmpty ? old?.name : draft.name,
                  caption: d.tr('Shop name', 'የሱቁ ስም', 'Maqaa suuqii'),
                ),
                DropdownButtonFormField<String>(
                  key: ValueKey(category),
                  initialValue: category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: d.tr('Category', 'ዘርፍ', 'Ramaddii'),
                  ),
                  items: [
                    for (final c in categories)
                      DropdownMenuItem(
                        value: c,
                        child: Text(switch (c) {
                          'Coffee' => d.tr(c, 'ቡና', 'Buna'),
                          'Culture' => d.tr(c, 'ባህል', 'Aadaa'),
                          'Nature' => d.tr(c, 'ተፈጥሮ', 'Uumama'),
                          'Dining' => d.tr(c, 'ምግብ ቤት', 'Mana nyaataa'),
                          'Shopping' => d.tr(c, 'ግብይት', 'Bittaa'),
                          'Hotel' => d.tr(c, 'ሆቴል', 'Hoteela'),
                          'Pharmacy' => d.tr(c, 'ፋርማሲ', 'Mana qorichaa'),
                          'Hardware' => d.tr(
                            c,
                            'የግንባታ ዕቃዎች',
                            'Meeshaalee ijaarsaa',
                          ),
                          _ => c,
                        }),
                      ),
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
                  caption: t(d, 'descriptionLabel'),
                  lines: 3,
                ),
                heading(d.tr('Location', 'አካባቢ', 'Bakka')),
                field(
                  'Address or landmark',
                  draft.area.isEmpty ? old?.area : draft.area,
                  caption: d.tr(
                    'Address or landmark',
                    'አድራሻ ወይም መለያ ቦታ',
                    'Teessoo ykn mallattoo bakka',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(t(d, 'shopLocation'), style: strong),
                  subtitle: Text(
                    shopPin?.label ??
                        d.tr(
                          'Choose a shop pin',
                          'በካርታ ላይ ቦታ ይምረጡ',
                          'Kaartaa irratti bakka filadhaa',
                        ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked = await open<MapPoint>(
                      context,
                      MapPickerPage(
                        title: t(d, 'shopLocation'),
                        latitude: mapCenter.latitude,
                        longitude: mapCenter.longitude,
                      ),
                    );
                    if (picked != null && mounted) {
                      setState(() => shopPin = picked);
                    }
                  },
                ),
                space,
                heading(
                  d.tr('Contact details', 'የመገኛ መረጃ', 'Odeeffannoo quunnamtii'),
                ),
                field(
                  'Phone',
                  draft.phone.isEmpty ? old?.phone : draft.phone,
                  caption: d.tr('Phone', 'ስልክ', 'Bilbila'),
                  optional: old != null && old!.phone.isEmpty,
                  prefix: '+251 ',
                  keyboard: TextInputType.phone,
                  pattern: RegExp(r'^[79]\d{8}$'),
                  error: d.tr(
                    'Use 9 digits starting with 7 or 9',
                    'በ7 ወይም በ9 የሚጀምሩ 9 አሃዞችን ያስገቡ',
                    'Lakkoofsa dijiitii 9 kan 7 ykn 9n jalqabu galchaa',
                  ),
                ),
                field(
                  'Telegram (optional)',
                  old?.telegram,
                  caption: d.tr(
                    'Telegram (optional)',
                    'Telegram (አማራጭ)',
                    'Telegram (dirqama miti)',
                  ),
                  optional: true,
                  prefix: 't.me/',
                  pattern: RegExp(r'^[a-zA-Z0-9_]+$'),
                  error: d.tr(
                    'Enter the username only',
                    'የተጠቃሚ ስም ብቻ ያስገቡ',
                    'Maqaa fayyadamaa qofa galchaa',
                  ),
                ),
                field(
                  'WhatsApp (optional)',
                  old?.whatsapp,
                  caption: d.tr(
                    'WhatsApp (optional)',
                    'WhatsApp (አማራጭ)',
                    'WhatsApp (dirqama miti)',
                  ),
                  optional: true,
                  prefix: 'wa.me/',
                  keyboard: TextInputType.phone,
                  pattern: RegExp(r'^\d{9,15}$'),
                  error: d.tr(
                    'Include the country code, digits only',
                    'የአገር ኮድ ጨምረው ቁጥር ብቻ ያስገቡ',
                    'Koodii biyyaa dabalatee lakkoofsa qofa galchaa',
                  ),
                ),
                heading(
                  d.tr(
                    'Hours and payments',
                    'የሥራ ሰዓትና ክፍያ',
                    'Sa’aatii fi kaffaltii',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(t(d, 'businessHours'), style: strong),
                  subtitle: Text(
                    d.tr(
                      '$openDays days open',
                      'በሳምንት $openDays ቀን ክፍት',
                      'Torbanitti guyyaa $openDays banaa',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final result = await open<List<String>>(
                      context,
                      Hours(d, hours),
                    );
                    if (result != null && mounted) {
                      setState(() => hours = result);
                    }
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  d.tr(
                    'Accepted payments',
                    'የሚቀበሏቸው ክፍያዎች',
                    'Kaffaltii fudhatamu',
                  ),
                  style: strong.copyWith(fontSize: 13),
                ),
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
                        label: Text(
                          p == 'Cash'
                              ? d.tr(p, 'ጥሬ ገንዘብ', 'Maallaqa callaa')
                              : p,
                        ),
                        selected: payments.contains(p),
                        onSelected: (v) => setState(() {
                          paymentsChosen = true;
                          v ? payments.add(p) : payments.remove(p);
                        }),
                      ),
                  ],
                ),
              ]),
            ),
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 680),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
                  onPressed: submit,
                  child: Text(d.tr('Save shop', 'ሱቁን አስቀምጥ', 'Suuqii kuusi')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Hours extends StatefulWidget {
  final List<String> hours;
  final Directory d;
  const Hours(this.d, this.hours, {super.key});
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
      title: Text(t(widget.d, 'businessHours')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, times),
          child: Text(t(widget.d, 'save')),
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
                title: Text(dayLabels[day][widget.d.language], style: strong),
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
                            '${i == 0 ? widget.d.tr('Open', 'መክፈቻ', 'Bana') : widget.d.tr('Close', 'መዝጊያ', 'Cufa')}  ${times[day].split('–')[i]}',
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
