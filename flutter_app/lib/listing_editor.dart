part of 'main.dart';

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
      : categories.contains(old?.category)
      ? old!.category
      : categories.first;
  late String photo = old?.image ?? '';
  late MapPoint? shopPin = old?.pin;
  MapPoint get mapCenter => shopPin ?? MapPoint.cityCenter;
  late List<String> hours = List.of(old?.hours ?? standardHours);
  late final Set<String> payments = {
    ...(draft.payments ?? old?.payments ?? ['Telebirr', 'CBE Birr', 'Cash']),
  };
  final fields = <String, TextEditingController>{};
  final categorySearch = TextEditingController();
  bool get adding => old == null && widget.proposal == null;
  int step = 0;
  bool categoryChosen = false;
  bool paymentsChosen = false;
  late bool service = old?.isService ?? false;
  late String trade =
      old?.isService == true && serviceCategories.contains(old?.category)
      ? old!.category
      : serviceCategories.last;
  late String mode = old?.serviceMode ?? 'on_site';
  late String pricing = old?.priceType ?? 'fixed';
  late final itemIds = List<int>.generate(old?.menu.length ?? 0, (i) => i);
  late int nextItem = old?.menu.length ?? 0;

  bool get mobileOnly => service && mode == 'mobile';
  bool get travels => service && mode != 'on_site';

  List<String> areas(String input) {
    final values = <String, String>{};
    for (final part in input.split(',')) {
      final value = part.trim();
      if (value.isNotEmpty) {
        values.putIfAbsent(value.toLowerCase(), () => value);
      }
    }
    return values.values.toList();
  }

  String localPhone(String text) => text
      .replaceAll(RegExp(r'[ ()-]'), '')
      .replaceFirst(RegExp(r'^(?:\+?251|0)'), '');

  num? amount(String? text) {
    final value = text?.trim() ?? '';
    if (!RegExp(
      r'^(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d{1,2})?$',
    ).hasMatch(value)) {
      return null;
    }
    final result = num.tryParse(value.replaceAll(',', ''));
    return result != null && result.isFinite && result < 1e12 ? result : null;
  }

  Widget priceField(
    String key,
    String caption,
    num? value, {
    bool optional = true,
  }) {
    final d = widget.d;
    return field(
      key,
      value?.toString(),
      caption: caption,
      optional: optional,
      keyboard: const TextInputType.numberWithOptions(decimal: true),
      validate: (text) {
        final price = amount(text);
        if (price == null) {
          return d.tr(
            'Enter a valid price in Birr',
            'ትክክለኛ ዋጋ በብር ያስገቡ',
            'Gatii sirrii birriidhaan galchi',
          );
        }
        if (key == 'priceMax') {
          final min = amount(fields['priceMin']?.text);
          if (min == null || price < min) {
            return d.tr(
              'Maximum must be at least the minimum',
              'ከፍተኛው ዋጋ ከዝቅተኛው አያንስ',
              'Gatiin olaanaan isa xiqqaa gadi hin ta’u',
            );
          }
        }
        return null;
      },
    );
  }

  List<Widget> serviceFields(Directory d) => [
    Text(
      d.tr('Service mode', 'የአገልግሎት ዓይነት', 'Akkaataa tajaajilaa'),
      style: display(21),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 6,
      children: [
        for (final value in ['on_site', 'mobile', 'both'])
          ChoiceChip(
            label: Text(
              serviceModeLabel(d, value),
              style: strong.copyWith(fontSize: 13),
            ),
            selected: mode == value,
            showCheckmark: false,
            onSelected: (_) => setState(() => mode = value),
          ),
      ],
    ),
    space,
    if (travels)
      field(
        'serviceAreas',
        old?.serviceAreas.join(', '),
        caption: d.tr(
          'Service areas',
          'የአገልግሎት አካባቢዎች',
          'Naannoolee tajaajilaa',
        ),
        hint: d.tr(
          'Separate with commas, e.g. Bole, Gerji',
          'በኮማ ይለዩ፣ ለምሳሌ ቦሌ፣ ገርጂ',
          'Koomaatiin adda baasi, fakkeenyaaf Bole, Gerji',
        ),
        validate: (text) => areas(text).isEmpty
            ? d.tr('Enter an area', 'አካባቢ ያስገቡ', 'Naannoo galchi')
            : null,
      ),
    Text(d.tr('Pricing', 'ዋጋ', 'Gatii'), style: display(21)),
    const SizedBox(height: 8),
    Wrap(
      spacing: 6,
      children: [
        for (final value in ['fixed', 'range', 'starting_from'])
          ChoiceChip(
            label: Text(
              priceTypeLabel(d, value),
              style: strong.copyWith(fontSize: 13),
            ),
            selected: pricing == value,
            showCheckmark: false,
            onSelected: (_) => setState(() => pricing = value),
          ),
      ],
    ),
    space,
    priceField(
      'priceMin',
      switch (pricing) {
        'range' => d.tr(
          'Minimum (Birr)',
          'ዝቅተኛ ዋጋ (ብር)',
          'Gatii xiqqaa (Birrii)',
        ),
        'starting_from' => d.tr(
          'Starting price (Birr)',
          'መነሻ ዋጋ (ብር)',
          'Gatii jalqabaa (Birrii)',
        ),
        _ => d.tr('Price (Birr)', 'ዋጋ (ብር)', 'Gatii (Birrii)'),
      },
      old?.priceMin,
      optional: pricing != 'range',
    ),
    if (pricing == 'range')
      priceField(
        'priceMax',
        d.tr('Maximum (Birr)', 'ከፍተኛ ዋጋ (ብር)', 'Gatii olaanaa (Birrii)'),
        old?.priceMax,
        optional: false,
      ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        d.tr(
          'Emergency / On-call',
          'አስቸኳይ / በጥሪ',
          'Ariifachiisaa / Waamichaan',
        ),
        style: strong,
      ),
      value: emergency,
      onChanged: (value) => setState(() => emergency = value),
    ),
    space,
  ];

  late bool emergency = old?.isEmergency ?? false;

  List<Widget> menuFields(Directory d) => [
    Text(
      d.tr('Menu & fixed prices', 'የዕቃዎች ዋጋ', 'Tarree fi gatii murtaa’aa'),
      style: display(21),
    ),
    for (final id in itemIds)
      Padding(
        key: ValueKey('item$id'),
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: field(
                'item$id',
                old?.menu.elementAtOrNull(id)?.name,
                caption: d.tr('Item name', 'የዕቃ ስም', 'Maqaa meeshaa'),
              ),
            ),
            gutter,
            Expanded(
              flex: 2,
              child: priceField(
                'amount$id',
                d.tr('Birr', 'ብር', 'Birrii'),
                old?.menu.elementAtOrNull(id)?.price,
                optional: false,
              ),
            ),
            IconButton(
              tooltip: d.tr('Remove item', 'አስወግድ', 'Haqi'),
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => itemIds.remove(id)),
            ),
          ],
        ),
      ),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => setState(() => itemIds.add(nextItem++)),
        icon: const Icon(Icons.add),
        label: Text(
          d.tr('Add item', 'ዕቃ ጨምር', 'Meeshaa dabali'),
          style: strong,
        ),
      ),
    ),
    space,
  ];

  @override
  void dispose() {
    categorySearch.dispose();
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> pick() async {
    final picked = await choosePhoto(context, widget.d, photo);
    if (picked != null && mounted) setState(() => photo = picked);
  }

  Widget field(
    String name,
    String? initial, {
    required String caption,
    bool optional = false,
    int lines = 1,
    String? prefix,
    String? hint,
    String? Function(String)? validate,
    RegExp? pattern,
    String? error,
    TextInputType? keyboard,
  }) => Padding(
    key: ValueKey(name),
    padding: const EdgeInsets.only(bottom: 18),
    child: TextFormField(
      controller: fields.putIfAbsent(
        name,
        () => TextEditingController(text: initial),
      ),
      decoration: InputDecoration(
        labelText: caption,
        prefixText: prefix,
        helperText: hint,
        helperMaxLines: 2,
      ),
      maxLines: lines,
      keyboardType: keyboard,
      validator: (s) {
        final text = s?.trim() ?? '';
        if (text.isEmpty) {
          return optional
              ? null
              : widget.d.tr(
                  'Enter ${caption.toLowerCase()}',
                  'ይህን መስክ ይሙሉ',
                  'Dirree kana guutaa',
                );
        }
        if (pattern != null && !pattern.hasMatch(text)) return error;
        return validate?.call(text);
      },
    ),
  );

  bool saving = false;
  Future<void> submit() async {
    if (saving) return;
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
    final coverage = travels
        ? areas(values['serviceAreas']!)
        : const <String>[];
    final phone = localPhone(values['Phone']!);
    final pin = mobileOnly ? null : shopPin;
    final s = Spot(
      old?.id ?? d.newListingId(),
      values['Shop name']!,
      service ? trade : category,
      mobileOnly ? coverage.first : values['Address or landmark']!,
      values['Description']!,
      service
          ? -1
          : switch (category) {
              'Coffee' => 0,
              'Culture' => 1,
              'Dining' => 2,
              'Shopping' => 3,
              _ => -1,
            },
      image: photo,
      landmark: mobileOnly || old?.area != values['Address or landmark']
          ? ''
          : old?.landmark ?? '',
      listingType: service ? 'service' : 'place',
      serviceMode: service ? mode : null,
      serviceAreas: coverage,
      priceType: service ? pricing : null,
      priceMin: service ? amount(values['priceMin']) : null,
      priceMax: service && pricing == 'range'
          ? amount(values['priceMax'])
          : null,
      isEmergency: service && emergency,
      menu: [
        if (!service)
          for (final id in itemIds)
            ListingItem(values['item$id']!, amount(values['amount$id'])!),
      ],
      phone: phone,
      contactPhone: service ? phone : null,
      telegram: cleanTelegram(values['Telegram (optional)']!),
      whatsapp: values['WhatsApp (optional)']!,
      hours: hours,
      payments: paymentOptions.where(payments.contains).toList(),
      latitude: pin?.latitude,
      longitude: pin?.longitude,
      ownerName: old != null && old!.ownerName.isNotEmpty
          ? old!.ownerName
          : (d.accountName.isNotEmpty ? d.accountName : 'Shop Owner Account'),
      owned: true,
      live: old?.live ?? true,
      stars: old?.stars ?? 0,
    );
    setState(() => saving = true);
    final previous = old?.image ?? '';
    final ok = await d.saveListing(s, old);
    if (!mounted) return;
    setState(() => saving = false);
    if (!ok) {
      message(context, 'Listing not saved. Check the details and try again.');
      return;
    }
    Navigator.pop(context, s);
    message(
      context,
      d.online
          ? d.tr('Listing saved', 'መዝገቡ ተቀምጧል', 'Galmeen kuufameera')
          : d.tr(
              'Listing saved on this device',
              'መዝገቡ በዚህ መሣሪያ ላይ ተቀምጧል',
              'Galmeen meeshaa kana irratti kuufameera',
            ),
    );
    if (previous.isNotEmpty && previous != photo) {
      await discardPhoto(d, previous);
    }
  }

  Widget typeToggle(Directory d, ColorScheme scheme) => SegmentedButton<bool>(
    showSelectedIcon: false,
    style: SegmentedButton.styleFrom(
      selectedBackgroundColor: scheme.primary,
      selectedForegroundColor: scheme.onPrimary,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      textStyle: strong.copyWith(fontSize: 13),
    ),
    segments: [
      ButtonSegment(
        value: false,
        label: Text(
          d.tr('Physical Place / Shop', 'ቦታ / ሱቅ', 'Bakka / Suuqii'),
          textAlign: TextAlign.center,
        ),
      ),
      ButtonSegment(
        value: true,
        label: Text(
          d.tr('Service Provider', 'አገልግሎት ሰጪ', 'Kennaa tajaajilaa'),
          textAlign: TextAlign.center,
        ),
      ),
    ],
    selected: {service},
    onSelectionChanged: (selection) =>
        setState(() => service = selection.single),
  );

  Widget photoField(Directory d) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (photo.isNotEmpty)
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: listingPhoto(photo, height: 160, fit: BoxFit.cover),
        ),
      OutlinedButton.icon(
        onPressed: pick,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(
          d.online
              ? (photo.isEmpty ? 'Add photo' : 'Change photo')
              : photo.isEmpty
              ? d.tr('Add photo', 'ፎቶ ጨምር', 'Suuraa dabali')
              : d.tr('Change photo', 'ፎቶ ቀይር', 'Suuraa jijjiiri'),
        ),
      ),
    ],
  );

  Widget nameField(Directory d) => field(
    'Shop name',
    draft.name.isEmpty ? old?.name : draft.name,
    caption: service
        ? d.tr('Provider name', 'የአገልግሎት ሰጪ ስም', 'Maqaa kennituu')
        : d.tr('Shop name', 'የሱቁ ስም', 'Maqaa suuqii'),
  );

  String categoryLabel(Directory d, String c) => switch (c) {
    'Coffee' => d.tr(c, 'ቡና', 'Buna'),
    'Culture' => d.tr(c, 'ባህል', 'Aadaa'),
    'Nature' => d.tr(c, 'ተፈጥሮ', 'Uumama'),
    'Dining' => d.tr(c, 'ምግብ ቤት', 'Mana nyaataa'),
    'Shopping' => d.tr(c, 'ግብይት', 'Bittaa'),
    'Hotel' => d.tr(c, 'ሆቴል', 'Hoteela'),
    'Pharmacy' => d.tr(c, 'ፋርማሲ', 'Mana qorichaa'),
    'Hardware' => d.tr(c, 'የግንባታ ዕቃዎች', 'Meeshaalee ijaarsaa'),
    _ => c,
  };

  Widget categoryPicker(
    Directory d, {
    required List<String> options,
    required String selected,
    required String Function(String) label,
    required ValueChanged<String> onSelected,
  }) {
    final query = categorySearch.text.trim().toLowerCase();
    final matches = options.where((c) {
      if (query.isEmpty) return true;
      return c.toLowerCase().contains(query) ||
          label(c).toLowerCase().contains(query);
    }).toList();
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('categorySearch'),
          controller: categorySearch,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: d.tr(
              'Search categories',
              'ዘርፎችን ይፈልጉ',
              'Ramaddii barbaadi',
            ),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: categorySearch.text.isEmpty
                ? null
                : IconButton(
                    tooltip: d.tr(
                      'Clear search',
                      'ፍለጋን አጽዳ',
                      'Barbaacha haqi',
                    ),
                    onPressed: () => setState(categorySearch.clear),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        if (matches.isEmpty)
          Text(
            d.tr(
              'No matching categories.',
              'ተመሳሳይ ዘርፍ አልተገኘም።',
              'Ramaddiin walsimu hin argamne.',
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final c in matches)
                ChoiceChip(
                  key: ValueKey('category:$c'),
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                  selectedColor: scheme.primary,
                  labelStyle: strong.copyWith(
                    fontSize: 13,
                    color: selected == c
                        ? scheme.onPrimary
                        : scheme.onSurface,
                  ),
                  label: Text(label(c)),
                  selected: selected == c,
                  onSelected: (_) => onSelected(c),
                ),
            ],
          ),
      ],
    );
  }

  Widget categoryField(Directory d) {
    if (service) {
      return categoryPicker(
        d,
        options: serviceCategories,
        selected: trade,
        label: (c) => serviceCategoryLabel(d, c),
        onSelected: (c) => setState(() => trade = c),
      );
    }
    return categoryPicker(
      d,
      options: categories,
      selected: category,
      label: (c) => categoryLabel(d, c),
      onSelected: (c) => setState(() {
        categoryChosen = true;
        category = c;
      }),
    );
  }

  Widget descriptionField(Directory d) => field(
    'Description',
    draft.description.isEmpty ? old?.about : draft.description,
    caption: t(d, 'descriptionLabel'),
    lines: 3,
  );

  Widget locationFields(Directory d, String pinTitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      field(
        'Address or landmark',
        draft.area.isEmpty
            ? (old?.mobileOnly == true ? null : old?.area)
            : draft.area,
        caption: d.tr(
          'Address or landmark',
          'አድራሻ ወይም መለያ ቦታ',
          'Teessoo ykn mallattoo bakka',
        ),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.location_on_outlined),
        title: Text(pinTitle, style: strong),
        subtitle: Text(
          shopPin?.label ??
              d.tr(
                service ? 'Choose a map pin' : 'Choose a shop pin',
                'በካርታ ላይ ቦታ ይምረጡ',
                'Kaartaa irratti bakka filadhaa',
              ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final picked = await open<MapPoint>(
            context,
            MapPickerPage(
              title: pinTitle,
              latitude: mapCenter.latitude,
              longitude: mapCenter.longitude,
            ),
          );
          if (picked != null && mounted) {
            setState(() => shopPin = picked);
          }
        },
      ),
    ],
  );

  Widget contactFields(Directory d) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      field(
        'Phone',
        draft.phone.isEmpty ? old?.phone : draft.phone,
        caption: service
            ? d.tr('Contact phone', 'የመገኛ ስልክ', 'Bilbila quunnamtii')
            : d.tr('Phone', 'ስልክ', 'Bilbila'),
        optional: !service && old != null && old!.phone.isEmpty,
        prefix: '+251 ',
        keyboard: TextInputType.phone,
        validate: (value) => d.isPhoneValid(localPhone(value))
            ? null
            : d.tr(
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
    ],
  );

  Widget paymentsSection(Directory d, ColorScheme scheme) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        d.tr('Accepted payments', 'የሚቀበሏቸው ክፍያዎች', 'Kaffaltii fudhatamu'),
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
    ],
  );

  Widget hoursTile(Directory d, int openDays) => ListTile(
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
      final result = await open<List<String>>(context, Hours(d, hours));
      if (result != null && mounted) {
        setState(() => hours = result);
      }
    },
  );

  List<({String title, List<Widget> body})> wizardSteps(
    Directory d,
    ColorScheme scheme,
  ) {
    final pinTitle = service
        ? d.tr('Provider location', 'የአገልግሎት ቦታ', 'Bakka tajaajilaa')
        : t(d, 'shopLocation');
    final contactTitle = d.tr(
      'Contact & payments',
      'መገኛና ክፍያ',
      'Quunnamtii fi kaffaltii',
    );
    final openDays = hours.where((s) => s != 'Closed').length;
    return [
      (
        title: d.tr('Basics', 'መሠረታዊ', 'Bu’uura'),
        body: [typeToggle(d, scheme), space, nameField(d)],
      ),
      (
        title: service
            ? d.tr('Service category', 'የአገልግሎት ዘርፍ', 'Ramaddii tajaajilaa')
            : d.tr('Category', 'ዘርፍ', 'Ramaddii'),
        body: [categoryField(d), space],
      ),
      (
        title: d.tr('Details', 'ዝርዝሮች', 'Bal’ina'),
        body: [photoField(d), space, descriptionField(d)],
      ),
      if (service) ...[
        (
          title: d.tr(
            'Service details',
            'የአገልግሎት ዝርዝሮች',
            'Bal’ina tajaajilaa',
          ),
          body: serviceFields(d),
        ),
        if (!mobileOnly)
          (
            title: d.tr('Location', 'አካባቢ', 'Bakka'),
            body: [locationFields(d, pinTitle), space],
          ),
      ] else ...[
        (
          title: d.tr('Location', 'አካባቢ', 'Bakka'),
          body: [locationFields(d, pinTitle), space],
        ),
        (
          title: d.tr('Menu & hours', 'ዕቃና ሰዓት', 'Meeshaa fi sa’aatii'),
          body: [
            ...menuFields(d),
            hoursTile(d, openDays),
            space,
          ],
        ),
      ],
      (
        title: contactTitle,
        body: [contactFields(d), space, paymentsSection(d, scheme)],
      ),
    ];
  }

  void next() {
    FocusScope.of(context).unfocus();
    if (!form.currentState!.validate()) return;
    setState(() => step++);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = widget.d;
    final pinTitle = service
        ? d.tr('Provider location', 'የአገልግሎት ቦታ', 'Bakka tajaajilaa')
        : t(d, 'shopLocation');
    final openDays = hours.where((s) => s != 'Closed').length;
    final wizard = adding
        ? wizardSteps(d, scheme)
        : const <({String title, List<Widget> body})>[];
    final index = adding
        ? (step < wizard.length ? step : wizard.length - 1)
        : 0;
    final percent = adding
        ? ((index + 1) * 100 / wizard.length).round()
        : 100;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 14),
      child: Text(text, style: display(21)),
    );
    return Scaffold(
      appBar: pageAppBar(
        context,
        title: Text(
          old == null
              ? t(d, 'addListing')
              : d.tr('Edit listing', 'መዝገብ አርትዕ', 'Galmee gulaali'),
          style: strong,
        ),
      ),
      body: Form(
        key: form,
        child: Column(
          children: [
            if (adding)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: wideScreen(context) ? 860.0 : 680.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          d.tr(
                            'Step ${index + 1} of ${wizard.length} · $percent% complete',
                            'ደረጃ ${index + 1} ከ${wizard.length} · $percent% ተጠናቅቋል',
                            'Tarkaanfii ${index + 1} keessaa ${wizard.length} · $percent% xumurameera',
                          ),
                          style: strong.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (index + 1) / wizard.length,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: PageList([
                if (adding) ...[
                  heading(wizard[index].title),
                  ...wizard[index].body,
                ] else ...[
                  typeToggle(d, scheme),
                  space,
                  if (widget.proposal != null)
                    Panel(
                      Text(
                        service
                            ? 'Review the AI draft. Check your service areas, pricing and phone number before saving.'
                            : 'Review the AI draft. Check the details, map pin and hours before saving.',
                      ),
                    ),
                  heading(
                    service
                        ? d.tr(
                            'Provider details',
                            'የአገልግሎት ሰጪ መረጃ',
                            'Odeeffannoo kennituu',
                          )
                        : d.tr('Shop details', 'የሱቅ መረጃ', 'Odeeffannoo suuqii'),
                  ),
                  photoField(d),
                  space,
                  nameField(d),
                  categoryField(d),
                  space,
                  descriptionField(d),
                  if (service) ...serviceFields(d),
                  if (!mobileOnly) ...[
                    heading(d.tr('Location', 'አካባቢ', 'Bakka')),
                    locationFields(d, pinTitle),
                    space,
                  ],
                  heading(
                    d.tr(
                      'Contact details',
                      'የመገኛ መረጃ',
                      'Odeeffannoo quunnamtii',
                    ),
                  ),
                  contactFields(d),
                  if (!service) ...[
                    ...menuFields(d),
                    heading(
                      d.tr(
                        'Hours and payments',
                        'የሥራ ሰዓትና ክፍያ',
                        'Sa’aatii fi kaffaltii',
                      ),
                    ),
                    hoursTile(d, openDays),
                    space,
                  ],
                  paymentsSection(d, scheme),
                ],
              ]),
            ),
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxWidth: wideScreen(context) ? 860.0 : 680.0,
                ),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: adding
                    ? Row(
                        children: [
                          if (index > 0) ...[
                            OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () => setState(() => step = index - 1),
                              child: Text(
                                d.tr('Back', 'ወደኋላ', 'Duubatti'),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: FilledButton(
                              onPressed: saving
                                  ? null
                                  : index < wizard.length - 1
                                  ? next
                                  : submit,
                              child: Text(
                                index < wizard.length - 1
                                    ? d.tr('Next', 'ቀጣይ', 'Itti aanu')
                                    : d.tr(
                                        'Save listing',
                                        'መዝገቡን አስቀምጥ',
                                        'Galmee kuusi',
                                      ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : FilledButton(
                        onPressed: saving ? null : submit,
                        child: Text(
                          d.tr(
                            'Save listing',
                            'መዝገቡን አስቀምጥ',
                            'Galmee kuusi',
                          ),
                        ),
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
    appBar: pageAppBar(
      context,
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
