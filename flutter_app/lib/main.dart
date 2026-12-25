import 'dart:async' show TimeoutException, StreamSubscription, Timer;
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data' show Uint8List;
import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks, kIsWeb;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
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
part 'talk_page.dart';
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
const desktopBreakpoint = 1100.0;
bool wideScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= desktopBreakpoint;
Color pageBackground(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xff101d19)
    : paper;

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
          scaffoldBackgroundColor: Colors.transparent,
          hoverColor: scheme.primary.withValues(alpha: .06),
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: _PremiumPageTransitionsBuilder(),
              TargetPlatform.iOS: _PremiumPageTransitionsBuilder(),
              TargetPlatform.linux: _PremiumPageTransitionsBuilder(),
              TargetPlatform.macOS: _PremiumPageTransitionsBuilder(),
              TargetPlatform.windows: _PremiumPageTransitionsBuilder(),
              TargetPlatform.fuchsia: _PremiumPageTransitionsBuilder(),
            },
          ),
          snackBarTheme: SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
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
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: scheme.primary, width: 1.6),
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
        builder: (context, child) => Stack(
          fit: StackFit.expand,
          children: [
            AppBackground(dark: data.dark),
            Column(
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
                              style: TextStyle(
                                color: scheme.onErrorContainer,
                              ),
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
          ],
        ),
        home: Shell(data, signInFailed: signInFailed),
      );
    },
  );
}

/// Soft blurred color wash behind every screen. Scaffolds are transparent so
/// this layer shows through everywhere; it only repaints when the theme flips.
class AppBackground extends StatelessWidget {
  final bool dark;
  const AppBackground({super.key, required this.dark});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _BackgroundPainter(dark),
      child: const SizedBox.expand(),
    ),
  );
}

class _BackgroundPainter extends CustomPainter {
  final bool dark;
  const _BackgroundPainter(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = dark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff0c1c17), Color(0xff152621)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xffe7f3eb), Color(0xfffdf4e2)],
          );
    canvas.drawRect(rect, Paint()..shader = base.createShader(rect));
    final radius = size.longestSide * .8;
    final blobs = dark
        ? [
            (const Alignment(-.85, -.9), const Color(0xff1f6d53), .55),
            (const Alignment(.95, -.55), const Color(0xff23526e), .45),
            (const Alignment(.5, 1.05), const Color(0xff6e5119), .38),
          ]
        : [
            (const Alignment(-.9, -.85), const Color(0xffa3e0c2), .9),
            (const Alignment(.92, -.6), const Color(0xfffbd48a), .85),
            (const Alignment(.35, 1.05), const Color(0xffb7d8f6), .75),
            (const Alignment(-.8, .95), const Color(0xfff6cfe0), .5),
          ];
    for (final (alignment, color, alpha) in blobs) {
      final center = alignment.withinRect(rect);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) =>
      oldDelegate.dark != dark;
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

class _WideBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget> actions;
  final double top;
  const _WideBar({
    required this.title,
    required this.actions,
    required this.top,
  });

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + top);

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top),
    child: SizedBox(
      height: kToolbarHeight,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Row(
            children: [
              if (Navigator.of(context).canPop())
                const BackButton()
              else
                const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: title,
                ),
              ),
              ...actions,
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    ),
  );
}

PreferredSizeWidget pageAppBar(
  BuildContext context, {
  required Widget title,
  List<Widget>? actions,
}) => wideScreen(context)
    ? _WideBar(
        title: title,
        actions: actions ?? const [],
        top: MediaQuery.paddingOf(context).top,
      )
    : AppBar(title: title, actions: actions);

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
    final wide = wideScreen(context);
    final maxWidth = wide && width == 680 ? 860.0 : width;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final list = ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        inset,
        wide ? 22 : 14,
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
        constraints: BoxConstraints(maxWidth: maxWidth),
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

/// Fades and lifts its child into place once on first build. [step] staggers
/// siblings so lists cascade in instead of popping all at once.
class Reveal extends StatefulWidget {
  final Widget child;
  final int step;
  const Reveal({super.key, required this.child, this.step = 0});

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  @override
  void initState() {
    super.initState();
    final delay = widget.step.clamp(0, 8).toInt() * 45;
    const settle = 420;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: delay + settle),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay / (delay + settle),
        1,
        curve: Curves.easeOutCubic,
      ),
    );
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _curve,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: _curve.value,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - _curve.value)),
        child: child,
      ),
    ),
  );
}

/// Gently lifts its child while a mouse pointer hovers it.
class HoverLift extends StatefulWidget {
  final Widget child;
  final double scale;
  final MouseCursor cursor;
  const HoverLift({
    super.key,
    required this.child,
    this.scale = 1.02,
    this.cursor = SystemMouseCursors.click,
  });

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.cursor,
    onEnter: (_) => setState(() => hovered = true),
    onExit: (_) => setState(() => hovered = false),
    child: AnimatedScale(
      scale: hovered ? widget.scale : 1,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: widget.child,
    ),
  );
}

/// Frosted-glass surface: blurs whatever scrolls behind it and tints it with
/// the page background so content stays legible over photos.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final double tint;
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.tint = .62,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: borderRadius,
    child: BackdropFilter(
      filter: ImageFilter.compose(
        inner: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        outer: ColorFilter.mode(
          pageBackground(context).withValues(alpha: tint),
          BlendMode.srcOver,
        ),
      ),
      child: child,
    ),
  );
}

/// Route transition shared by every pushed page: a soft fade with a short
/// upward slide and settle.
class _PremiumPageTransitionsBuilder extends PageTransitionsBuilder {
  const _PremiumPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curve = CurveTween(curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve.animate(animation),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .04),
          end: Offset.zero,
        ).chain(curve).animate(animation),
        child: ScaleTransition(
          scale: Tween<double>(
            begin: .985,
            end: 1,
          ).chain(curve).animate(animation),
          child: child,
        ),
      ),
    );
  }
}

/// Fades and slides the tab body when the selected tab changes while the
/// IndexedStack underneath stays mounted, so tabs keep their state.
class _TabTransition extends StatefulWidget {
  final int index;
  final Widget child;
  const _TabTransition({required this.index, required this.child});

  @override
  State<_TabTransition> createState() => _TabTransitionState();
}

class _TabTransitionState extends State<_TabTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: 1,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _fade = Tween<double>(
    begin: .35,
    end: 1,
  ).animate(_curve);
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, .012),
    end: Offset.zero,
  ).animate(_curve);

  @override
  void didUpdateWidget(_TabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: SlideTransition(position: _slide, child: widget.child),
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

  void select(int i) {
    if (i == 4 && !wideScreen(context)) {
      open(context, ProfilePage(widget.data));
      return;
    }
    setState(() => index = i);
  }
  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final destinations = _destinations(d);
    final pages = _TabTransition(
      index: index,
      child: IndexedStack(
        index: index,
        children: [
          Discover(d),
          Talks(d),
          Collection(d, () => select(0)),
          MyListings(d),
          Settings(d),
        ],
      ),
    );
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(0);
      },
      child: wideScreen(context)
          ? Scaffold(
              key: scaffoldKey,
              body: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TopNav(d, destinations, index, select),
                    Expanded(child: pages),
                  ],
                ),
              ),
            )
          : Scaffold(
              key: scaffoldKey,
              extendBody: true,
              drawer: _AppDrawer(d, destinations, index, select),
              body: SafeArea(bottom: false, child: pages),
              bottomNavigationBar: _AppNavigation(
                destinations.take(4).toList(),
                index,
                select,
              ),
            ),
    );
  }
}

class Settings extends StatelessWidget {
  final Directory d;
  final bool showHeading;
  const Settings(this.d, {super.key, this.showHeading = true});

  String get _name => d.needsSignIn
      ? 'Guest explorer'
      : d.profile.isEmpty
      ? (d.online ? 'Explorer' : 'Guest explorer')
      : d.profile;

  String get _email => d.online
      ? d.store!.client.auth.currentUser?.email ?? ''
      : '';

  String get _initials {
    if (d.needsSignIn) return '';
    final source = d.profile.trim().isNotEmpty ? d.profile.trim() : _email;
    final words = source
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    if (words.length == 1) {
      return words.first.characters.first.toUpperCase();
    }
    return '${words.first.characters.first}${words.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rowStyle = strong.copyWith(fontSize: 15);
    final divider = Divider(
      height: 22,
      thickness: 1,
      color: scheme.outlineVariant.withValues(alpha: .35),
    );
    return PageList([
      if (showHeading) ...[
        space,
        Text(d.tr('Profile', 'መገለጫ', 'Eenyummaa'), style: display(36)),
        space,
      ],
      Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff1b6751), Color(0xff0c3a2c)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: .08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: gold,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .2),
                      width: 2,
                    ),
                  ),
                  child: _initials.isEmpty
                      ? const Icon(
                          Icons.person_rounded,
                          size: 36,
                          color: Color(0xff143b2e),
                        )
                      : Text(
                          _initials,
                          style: display(
                            28,
                          ).copyWith(color: const Color(0xff143b2e)),
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name,
                        style: display(24).copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.needsSignIn
                            ? 'Browsing as guest. Sign in only for AI, listings and reviews.'
                            : d.online
                            ? (_email.isEmpty ? 'Signed in' : _email)
                            : 'Your profile is stored on this device.',
                        style: strong.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontVariations: const [FontVariation('wght', 500)],
                          color: Colors.white.withValues(alpha: .78),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (d.needsSignIn)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: const Color(0xff152f26),
                ),
                onPressed: () => open(
                  context,
                  SignInPage(
                    client: d.store!.client,
                    reason:
                        'Sign in to use AI chat, create or manage listings, and post reviews.',
                  ),
                ),
                icon: const Icon(Icons.login_rounded, size: 19),
                label: Text(d.tr('Sign in', 'ግባ', 'Seeni')),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .16),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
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
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: Text(
                        !d.online && d.profile.isEmpty
                            ? 'Create local profile'
                            : 'Edit name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (d.online || d.profile.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: .38),
                        ),
                        minimumSize: const Size(48, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: ['Ethiopic'],
                          fontVariations: [FontVariation('wght', 700)],
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      onPressed: d.online
                          ? d.signOut
                          : () => d.preferences(name: ''),
                      icon: Icon(
                        d.online
                            ? Icons.logout_rounded
                            : Icons.swap_horiz_rounded,
                        size: 18,
                      ),
                      label: Text(
                        d.online ? 'Sign out' : 'Switch to guest',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
        child: Text(
          d.tr('Preferences', 'ምርጫዎች', 'Filannoowwan'),
          style: strong.copyWith(fontSize: 13, color: scheme.primary),
        ),
      ),
      Panel(
        Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.dark_mode_outlined),
              title: Text(
                d.tr('Dark mode', 'ጨለማ ገጽታ', 'Haala dukkanaa'),
                style: rowStyle,
              ),
              value: d.dark,
              onChanged: (v) {
                d.preferences(night: v);
              },
            ),
            divider,
            PopupMenuButton<int>(
              tooltip: d.tr('Change language', 'ቋንቋ ቀይር', 'Afaan jijjiiri'),
              initialValue: d.language,
              onSelected: (value) {
                d.preferences(locale: value);
              },
              itemBuilder: (_) => [
                for (final (i, language) in languages.indexed)
                  PopupMenuItem(
                    value: i,
                    child: Row(
                      children: [
                        Expanded(child: Text(language, style: strong)),
                        if (d.language == i)
                          Icon(Icons.check_rounded, color: scheme.primary),
                      ],
                    ),
                  ),
              ],
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.language_rounded),
                title: Text(
                  d.tr('Navigation language', 'ቋንቋ', 'Afaan'),
                  style: rowStyle,
                ),
                subtitle: Text(
                  languages[d.language],
                  style: strong.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    fontVariations: const [FontVariation('wght', 500)],
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                trailing: const Icon(Icons.unfold_more_rounded),
              ),
            ),
            divider,
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(
                d.tr('About Ethio-spots', 'ስለ Ethio-spots', 'Waa’ee Ethio-spots'),
                style: rowStyle,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => aboutApp(context, d),
            ),
          ],
        ),
      ),
    ]);
  }
}

class ProfilePage extends StatelessWidget {
  final Directory d;
  const ProfilePage(this.d, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) => Scaffold(
      appBar: pageAppBar(
        context,
        title: Text(d.tr('Profile', 'መገለጫ', 'Eenyummaa'), style: display(24)),
      ),
      body: Settings(d, showHeading: false),
    ),
  );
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
