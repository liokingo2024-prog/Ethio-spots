import 'dart:async' show TimeoutException, StreamSubscription;
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks, kIsWeb;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'ai_api.dart';
import 'directory.dart';
import 'directions.dart';
import 'embeddings.dart';
import 'google_auth.dart';

part 'supabase_auth.dart';
part 'i18n.dart';
part 'discovery.dart';
part 'details.dart';
part 'studio.dart';
part 'listing_widgets.dart';
part 'workspace.dart';
part 'navigation.dart';
part 'map.dart';
part 'shop_directions.dart';
part 'assistant.dart';
part 'assistant_activity.dart';

const pine = Color(0xff10523f);
const gold = Color(0xffedac34);
const paper = Color(0xfffaf9f4);
const space = SizedBox(height: 16);
const gutter = SizedBox(width: 10);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'MinishLab potion-base-2M',
    ], await rootBundle.loadString('assets/Potion-LICENSE.txt'));
  });
  await _bootstrap(await SharedPreferences.getInstance());
}

Future<void> _loadSearch(Directory directory) async {
  // Let the first screen paint while the browser downloads the model.
  try {
    directory.enableModel(await Embeddings.load());
  } on Exception catch (error) {
    debugPrint('Semantic matching unavailable: $error');
  } on FlutterError catch (error) {
    debugPrint('Semantic matching unavailable: $error');
  }
}

class EthioSpots extends StatelessWidget {
  final Directory data;
  final bool signInFailed;
  const EthioSpots(this.data, {super.key, this.signInFailed = false});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: data,
    builder: (context, _) {
      final scheme =
          ColorScheme.fromSeed(
            seedColor: pine,
            brightness: data.dark ? Brightness.dark : Brightness.light,
          ).copyWith(
            primary: data.dark ? const Color(0xff9de4c1) : pine,
            surface: data.dark ? const Color(0xff192923) : Colors.white,
            onSurface: data.dark ? paper : const Color(0xff152f26),
          );
      final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: .5),
        ),
      );
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Ethio-spots',
        theme: ThemeData(
          colorScheme: scheme,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['Ethiopic'],
          scaffoldBackgroundColor: data.dark ? const Color(0xff101d19) : paper,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            scrolledUnderElevation: 0,
            centerTitle: false,
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 52),
              textStyle: const TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['Ethiopic'],
                fontVariations: [FontVariation('wght', 700)],
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: scheme.surface,
            border: border,
            enabledBorder: border,
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
        builder: (context, child) => Column(
          children: [
            if (data.cloudError case final error?)
              Material(
                color: scheme.errorContainer,
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      gutter,
                      Expanded(
                        child: Text(
                          error,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Dismiss',
                        onPressed: data.dismissError,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
              ),
            if (data.storageError)
              Material(
                color: scheme.errorContainer,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      'Storage full or unavailable. Recent changes may disappear after restart.',
                      style: TextStyle(color: scheme.onErrorContainer),
                    ),
                  ),
                ),
              ),
            Expanded(child: child!),
          ],
        ),
        home: Shell(data, signInFailed: signInFailed),
      );
    },
  );
}

TextStyle display(double size) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: const ['Ethiopic'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -.65,
  height: 1.12,
);
const strong = TextStyle(
  fontWeight: FontWeight.w700,
  fontVariations: [FontVariation('wght', 700)],
);
const label = TextStyle(
  fontWeight: FontWeight.w800,
  letterSpacing: 1.7,
  fontSize: 11,
);
void message(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
Future<T?> open<T>(BuildContext context, Widget page) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

class PageList extends StatelessWidget {
  final List<Widget> children;
  final double width;
  final Widget? floatingButton;
  const PageList(
    this.children, {
    this.width = 680,
    this.floatingButton,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    const inset = 20.0;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final list = ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        inset,
        14,
        inset,
        bottom + (floatingButton == null ? 36 : 92),
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ],
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: floatingButton == null
            ? list
            : Stack(
                children: [
                  list,
                  Positioned(
                    right: inset,
                    bottom: bottom + 10,
                    child: floatingButton!,
                  ),
                ],
              ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  const Panel(this.child, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: child,
  );
}

class Shell extends StatefulWidget {
  final Directory data;
  final bool signInFailed;
  const Shell(this.data, {super.key, this.signInFailed = false});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  int index = 0;
  @override
  void initState() {
    super.initState();
    index = widget.data.landingTab.clamp(0, 3);
    widget.data.landingTab = 0;
    if (widget.signInFailed && widget.data.store != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        open(
          context,
          SignInPage(
            client: widget.data.store!.client,
            initialError:
                'Sign-in was cancelled or the link expired. Please try again.',
          ),
        );
      });
    }
  }

  void select(int i) => setState(() => index = i);
  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final destinations = _destinations(d);
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(0);
      },
      child: Scaffold(
        key: scaffoldKey,
        extendBody: true,
        drawer: _AppDrawer(d, destinations, index, select),
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: index,
            children: [
              Discover(d),
              Collection(d, () => select(0)),
              MyListings(d),
              Settings(d),
            ],
          ),
        ),
        bottomNavigationBar: _AppNavigation(destinations, index, select),
      ),
    );
  }
}

class Settings extends StatelessWidget {
  final Directory d;
  const Settings(this.d, {super.key});
  @override
  Widget build(BuildContext context) => PageList([
    space,
    Text(d.tr('Profile', 'መገለጫ', 'Eenyummaa'), style: display(36)),
    space,
    Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.account_circle_rounded, size: 64, color: gold),
          space,
          Text(
            d.needsSignIn
                ? 'Guest explorer'
                : d.profile.isEmpty
                ? (d.online ? 'Explorer' : 'Guest explorer')
                : d.profile,
            textAlign: TextAlign.center,
            style: display(24),
          ),
          Text(
            d.needsSignIn
                ? 'Browsing as guest. Sign in only for AI, listings and reviews.'
                : d.online
                ? d.store!.client.auth.currentUser?.email ?? 'Signed in'
                : 'Your profile is stored on this device.',
            textAlign: TextAlign.center,
          ),
          space,
          if (d.needsSignIn)
            FilledButton(
              onPressed: () => open(
                context,
                SignInPage(
                  client: d.store!.client,
                  reason:
                      'Sign in to use AI chat, create or manage listings, and post reviews.',
                ),
              ),
              child: Text(d.tr('Sign in', 'ግባ', 'Seeni')),
            )
          else ...[
            FilledButton(
              onPressed: () async {
                final name = await ask(
                  context,
                  d,
                  d.online ? 'Profile' : 'Local profile',
                  'Display name',
                  initial: d.profile,
                );
                if (name != null) {
                  d.preferences(name: name);
                }
              },
              child: Text(
                !d.online && d.profile.isEmpty
                    ? 'Create local profile'
                    : 'Edit name',
              ),
            ),
            if (d.online)
              TextButton(onPressed: d.signOut, child: const Text('Sign out'))
            else if (d.profile.isNotEmpty)
              TextButton(
                onPressed: () {
                  d.preferences(name: '');
                },
                child: const Text('Switch to guest'),
              ),
          ],
        ],
      ),
    ),
    Panel(
      Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text(d.tr('Dark mode', 'ጨለማ ገጽታ', 'Haala dukkanaa')),
            value: d.dark,
            onChanged: (v) {
              d.preferences(night: v);
            },
          ),
          DropdownButtonFormField<int>(
            key: ValueKey(d.language),
            isExpanded: true,
            initialValue: d.language,
            decoration: InputDecoration(
              labelText: d.tr('Navigation language', 'ቋንቋ', 'Afaan'),
            ),
            items: [
              for (int i = 0; i < languages.length; i++)
                DropdownMenuItem(value: i, child: Text(languages[i])),
            ],
            onChanged: (i) {
              d.preferences(locale: i!);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: const Text('About Ethio-spots'),
            onTap: () => aboutApp(context, d),
          ),
        ],
      ),
    ),
  ]);
}

Future<String?> ask(
  BuildContext context,
  Directory d,
  String title,
  String hint, {
  String initial = '',
}) async {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        decoration: InputDecoration(labelText: hint),
        onChanged: (s) => value = s,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(t(d, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
          },
          child: Text(t(d, 'save')),
        ),
      ],
    ),
  );
}
