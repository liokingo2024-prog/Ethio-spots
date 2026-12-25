part of 'main.dart';

String cleanTelegram(String raw) {
  var value = raw.trim();
  value = value.replaceFirst(
    RegExp(r'^(https?://)?(www\.)?t\.me/', caseSensitive: false),
    '',
  );
  if (value.startsWith('@')) value = value.substring(1);
  return value;
}

// Cloudflare Worker that stores photos in R2 (see cloudflare/photos/worker.mjs).
const _photoWorker = String.fromEnvironment(
  'PHOTO_WORKER_URL',
  defaultValue: 'https://ethio-photos.liokingo2024.workers.dev',
);

Future<String?> choosePhoto(
  BuildContext context,
  Directory d,
  String current,
) async {
  if (!d.online) return pickPhoto(context);
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.cloud_upload_outlined),
            title: Text('Upload photo', style: strong),
            subtitle: const Text('Pick an image from your device'),
            onTap: () => Navigator.pop(ctx, 'upload'),
          ),
          ListTile(
            leading: const Icon(Icons.link_rounded),
            title: Text('Use image link', style: strong),
            subtitle: const Text('Paste a public HTTPS image URL'),
            onTap: () => Navigator.pop(ctx, 'link'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (!context.mounted) return null;
  if (choice == 'upload') return uploadPhoto(context, d);
  if (choice != 'link') return null;
  final raw = await ask(
    context,
    d,
    'External photo',
    'Public HTTPS image URL',
    initial: current,
  );
  if (raw == null) return null;
  try {
    SupabaseStore.photoUrl(raw);
    return raw;
  } on FormatException catch (e) {
    if (context.mounted) message(context, e.message);
    return null;
  }
}

Future<String?> uploadPhoto(BuildContext context, Directory d) async {
  final token = d.store?.client.auth.currentSession?.accessToken;
  if (token == null) {
    message(context, 'Sign in to upload photos.');
    return null;
  }
  if (_photoWorker.isEmpty) {
    message(context, 'Photo upload is not set up yet.');
    return null;
  }
  final picked = await pickPhotoFile(context, maxSide: 1600, quality: 82);
  if (picked == null || !context.mounted) return null;
  if (picked.bytes.length > 5000000) {
    message(context, 'Choose a smaller image (under 5 MB).');
    return null;
  }
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: const AlertDialog(
        content: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            SizedBox(width: 18),
            Expanded(child: Text('Uploading photo…')),
          ],
        ),
      ),
    ),
  );
  String? url;
  String? error;
  try {
    final response = await http
        .post(
          Uri.parse('$_photoWorker/upload'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': picked.type,
          },
          body: picked.bytes,
        )
        .timeout(const Duration(seconds: 45));
    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = jsonDecode(response.body);
      final value = body is Map ? body['url'] : null;
      if (value is String && value.startsWith('https://')) url = value;
    } else if (response.statusCode == 401) {
      error = 'Sign in again to upload photos.';
    } else if (response.statusCode == 413) {
      error = 'That photo is too large. Choose a smaller image.';
    }
  } catch (_) {}
  if (!context.mounted) return null;
  Navigator.of(context, rootNavigator: true).pop();
  if (url == null) {
    message(
      context,
      error ?? 'Could not upload photo. Check your connection and try again.',
    );
  }
  return url;
}

Widget listingPhoto(
  String value, {
  double? width,
  double? height,
  required BoxFit fit,
}) {
  if (value.startsWith('https://')) {
    return Image.network(
      value,
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.low,
      errorBuilder: (_, _, _) => SizedBox(
        width: width,
        height: height,
        child: const ColoredBox(
          color: pine,
          child: Icon(Icons.broken_image_outlined, color: paper),
        ),
      ),
    );
  }
  return Image.memory(
    base64Decode(value),
    width: width,
    height: height,
    fit: fit,
    filterQuality: FilterQuality.low,
  );
}

// Best-effort removal of a photo this app uploaded to the photo Worker. Links
// that are not ours or still used by another listing or review are kept.
Future<void> discardPhoto(Directory d, String url) async {
  if (!url.startsWith('$_photoWorker/photos/')) return;
  if (d.spots.any((s) => s.image == url) ||
      d.reviews.any((r) => r.photo == url)) {
    return;
  }
  final token = d.store?.client.auth.currentSession?.accessToken;
  if (token == null) return;
  try {
    await http
        .delete(Uri.parse(url), headers: {'Authorization': 'Bearer $token'})
        .timeout(const Duration(seconds: 15));
  } catch (_) {
    // The listing change already succeeded; a leftover file can be removed later.
  }
}

Future<({Uint8List bytes, String type})?> pickPhotoFile(
  BuildContext context, {
  int maxSide = 960,
  int quality = 78,
}) async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: maxSide.toDouble(),
      maxHeight: maxSide.toDouble(),
      imageQuality: quality,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final mime = file.mimeType;
    final name = file.name.toLowerCase();
    final type = mime != null && mime.startsWith('image/')
        ? mime
        : name.endsWith('.png')
        ? 'image/png'
        : name.endsWith('.webp')
        ? 'image/webp'
        : name.endsWith('.gif')
        ? 'image/gif'
        : 'image/jpeg';
    return (bytes: bytes, type: type);
  } on PlatformException {
    if (context.mounted) message(context, 'Could not open your gallery.');
    return null;
  }
}

Future<String?> pickPhoto(BuildContext context) async {
  final picked = await pickPhotoFile(context);
  if (picked == null) return null;
  if (picked.bytes.length > 600000) {
    if (context.mounted) {
      message(context, 'Choose a smaller image (under 600 KB).');
    }
    return null;
  }
  return base64Encode(picked.bytes);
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

class MyListings extends StatefulWidget {
  final Directory d;
  const MyListings(this.d, {super.key});

  @override
  State<MyListings> createState() => _MyListingsState();
}

enum _Visibility { all, visible, hidden, missingPin }

class _MyListingsState extends State<MyListings> {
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
    if (!ensureSignedIn(
      context,
      d,
      d.tr(
        'Sign in to create and manage listings.',
        'ዝርዝር ለመፍጠርና ለማስተዳደር ይግቡ።',
        'Tarree uumuufi bulchuuf seeni.',
      ),
    )) {
      return;
    }
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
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
    if (d.needsSignIn) {
      return PageList([
        const SizedBox(height: 8),
        Text(t(d, 'myListings'), style: display(27)),
        space,
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.storefront_outlined, size: 48, color: gold),
              space,
              Text(
                d.tr(
                  'Sign in to add and manage your listings. You can browse shops and services without an account.',
                  'ዝርዝሮችን ለመጨመርና ለማስተዳደር ይግቡ። ያለ መለያ ሱቆችን መመልከት ይችላሉ።',
                  'Galmeewwan kee dabaliifi bulchuuf seeni. Galmeewwan malee akkaataa ilaaluu ni dandeessu.',
                ),
                textAlign: TextAlign.center,
              ),
              space,
              FilledButton.icon(
                onPressed: () => open(
                  context,
                  SignInPage(
                    client: d.store!.client,
                    reason: d.tr(
                      'Sign in to create and manage listings.',
                      'ዝርዝር ለመፍጠርና ለማስተዳደር ይግቡ።',
                      'Tarree uumuufi bulchuuf seeni.',
                    ),
                  ),
                ),
                icon: const Icon(Icons.login_rounded),
                label: Text(d.tr('Sign in', 'ግባ', 'Seeni')),
              ),
            ],
          ),
        ),
      ]);
    }
    // Locally created shops have timestamp IDs. Show the newest above the examples.
    final created = <Spot>[];
    final examples = <Spot>[];
    for (final shop in d.shops) {
      (int.tryParse(shop.id) == null ? examples : created).add(shop);
    }
    final shops = [...created.reversed, ...examples];
    final query = search.text.trim().toLowerCase();
    final results = shops.where((s) {
      final terms = [
        s.name,
        s.area,
        s.category,
        ...s.serviceAreas,
        if (s.isService) 'service',
      ];
      if (query.isNotEmpty &&
          !terms.any((v) => v.toLowerCase().contains(query))) {
        return false;
      }
      return switch (filter) {
        _Visibility.all => true,
        _Visibility.visible => s.live,
        _Visibility.hidden => !s.live,
        _Visibility.missingPin => !s.mobileOnly && !s.hasPin,
      };
    }).toList();
    final filters = {
      _Visibility.all: t(d, 'allListings'),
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
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(t(d, 'myListings'), style: display(27)),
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
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(t(d, 'addListing')),
              ),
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
                  'Add your first listing to get started.',
                  'ለመጀመር የመጀመሪያ መዝገብዎን ያክሉ።',
                  'Jalqabuuf galmee keessan isa jalqabaa dabalaa.',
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
              tooltip: d.tr('Filter listings', 'ሱቆችን አጣራ', 'Suuqota calali'),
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
                    'No matching listings',
                    'የሚዛመድ ሱቅ የለም',
                    'Suuqiin walsimu hin jiru',
                  ),
                  style: strong,
                ),
                TextButton(
                  onPressed: reset,
                  child: Text(
                    d.tr(
                      'Show all listings',
                      'ሁሉንም ሱቆች አሳይ',
                      'Galmeewwan hunda agarsiisi',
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
        title: Text(d.tr('Delete listing?', 'ሱቁ ይሰረዝ?', 'Suuqii haquu?')),
        content: Text(
          d.tr(
            d.online
                ? 'Delete ${shop.name} and its reviews for everyone? This cannot be undone.'
                : 'Remove ${shop.name} and all its reviews from this device? This cannot be undone.',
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
    if (ok != true) return;
    final photos = [
      shop.image,
      for (final review in d.forSpot(shop)) review.photo,
    ];
    if (!await d.deleteShop(shop)) return;
    for (final photo in photos) {
      await discardPhoto(d, photo);
    }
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
        d.tr('Preview listing', 'የመዝገቡን ገጽ ይመልከቱ', 'Fuula galmee ilaali'),
        () => open(context, Details(d, shop)),
      ),
      (
        Icon(Icons.forum_outlined, color: scheme.primary, size: 20),
        t(d, 'reviews'),
        () => open(context, Inbox(d, shop: shop)),
      ),
      if (!shop.mobileOnly)
        (
          Icon(Icons.pin_drop_outlined, color: scheme.primary, size: 20),
          shop.hasPin
              ? d.tr(
                  'Move map pin',
                  'የካርታ ምልክት አንቀሳቅስ',
                  'Mallattoo kaartaa sochoosi',
                )
              : d.tr(
                  'Add map pin',
                  'የካርታ ምልክት ጨምር',
                  'Mallattoo kaartaa dabali',
                ),
          () => setPin(context),
        ),
      (
        _ShopIcon.assistant(color: scheme.primary, size: 20),
        t(d, 'shopAssistant'),
        () => open(context, ShopAssistant(d, owner: true, spot: shop)),
      ),
      (
        Icon(Icons.delete_outline, color: scheme.error, size: 20),
        d.tr('Delete listing', 'መዝገብ ሰርዝ', 'Galmee haqi'),
        () => delete(context),
      ),
    ];
    void toggle(bool value) {
      d.visibility(shop, value);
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
                    if (shop.isService) _ServiceSummary(d, shop),
                    const SizedBox(height: 4),
                    Text(
                      shop.locationLabel,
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
