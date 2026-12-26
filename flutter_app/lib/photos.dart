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
