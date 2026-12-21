import 'dart:async' show TimeoutException;
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks, kIsWeb;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'ai_api.dart';
import 'directory.dart';
import 'directions.dart';
import 'embeddings.dart';

part 'i18n.dart';
part 'discovery.dart';
part 'details.dart';
part 'studio.dart';
part 'onboarding.dart';
part 'workspace.dart';
part 'map.dart';
part 'shop_directions.dart';
part 'assistant.dart';
part 'assistant_activity.dart';
part 'ai_settings.dart';
part 'draft_page.dart';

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
  final directory = Directory(await SharedPreferences.getInstance());
  runApp(EthioSpots(directory));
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
  const EthioSpots(this.data, {super.key});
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
        home: data.onboarded ? Shell(data) : OnboardingFlow(data),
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
  const PageList(this.children, {this.width = 680, super.key});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ],
      ),
    ),
  );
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
  const Shell(this.data, {super.key});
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
  }

  void select(int i) => setState(() => index = i);
  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(0);
      },
      child: Scaffold(
        key: scaffoldKey,
        drawer: AppDrawer(d, onTab: select),
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: index,
            children: [
              Discover(d),
              Collection(d, () => select(0)),
              MyShops(d),
              Settings(d),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          height: 72,
          backgroundColor: Theme.of(context).colorScheme.surface,
          indicatorColor: Theme.of(
            context,
          ).colorScheme.primary.withValues(alpha: .13),
          selectedIndex: index,
          onDestinationSelected: select,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore),
              label: d.tr('Explore', 'ያስሱ', 'Sakatta’i'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.bookmark_border_rounded),
              selectedIcon: const Icon(Icons.bookmark_rounded),
              label: d.tr('Saved', 'የተቀመጡ', 'Kuufame'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.storefront_outlined),
              selectedIcon: const Icon(Icons.store_rounded),
              label: t(d, 'myShops'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: d.tr('Profile', 'መገለጫ', 'Eenyummaa'),
            ),
          ],
        ),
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
            d.profile.isEmpty ? 'Guest explorer' : d.profile,
            textAlign: TextAlign.center,
            style: display(24),
          ),
          const Text(
            'Your profile is stored on this device.',
            textAlign: TextAlign.center,
          ),
          if (d.role.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                d.role == 'owner' ? 'Shop Owner' : 'Customer',
                textAlign: TextAlign.center,
                style: strong.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          space,
          FilledButton(
            onPressed: () async {
              final name = await ask(
                context,
                d,
                'Local profile',
                'Display name',
                initial: d.profile,
              );
              if (name != null) {
                d.profile = name;
                d.persist();
              }
            },
            child: Text(
              d.profile.isEmpty ? 'Create local profile' : 'Edit name',
            ),
          ),
          if (d.profile.isNotEmpty)
            TextButton(
              onPressed: () {
                d.profile = '';
                d.persist();
              },
              child: const Text('Switch to guest'),
            ),
        ],
      ),
    ),
    Panel(
      Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.auto_awesome_rounded),
            title: Text(aiSettingsTitle(d), style: strong),
            subtitle: Text(
              d.connection?.label ?? 'Connect an API for chat and drafts',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(context, AiSettings(d)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text(d.tr('Dark mode', 'ጨለማ ገጽታ', 'Haala dukkanaa')),
            value: d.dark,
            onChanged: (v) {
              d.dark = v;
              d.persist();
            },
          ),
          DropdownButtonFormField<int>(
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
              d.language = i!;
              d.persist();
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: const Text('About Ethio-spots'),
            onTap: () => aboutApp(context),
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
