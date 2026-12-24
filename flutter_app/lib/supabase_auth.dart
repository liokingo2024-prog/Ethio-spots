part of 'main.dart';

// Public client configuration. Use both overrides together for another project.
const _urlOverride = String.fromEnvironment('SUPABASE_URL');
const _keyOverride = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const _useDefaultProject = _urlOverride == '' && _keyOverride == '';
const _projectUrl = _useDefaultProject
    ? 'https://txwjghrwbxeruhimkxcg.supabase.co'
    : _urlOverride;
const _publicKey = _useDefaultProject
    ? 'sb_publishable_GwNvX0MixfaIML1TBEQdSQ_ePiPDz7G'
    : _keyOverride;
const _demo = bool.fromEnvironment('DEMO_MODE');
const _google = bool.fromEnvironment(
  'SUPABASE_GOOGLE_ENABLED',
  defaultValue: true,
);

String? _redirect({bool recovery = false}) {
  if (!kIsWeb) return null;
  return authRedirect(Uri.base, recovery: recovery).toString();
}

Future<void> _bootstrap(SharedPreferences prefs) async {
  if (_demo && _useDefaultProject) {
    final directory = Directory(prefs);
    runApp(EthioSpots(directory));
    await _loadSearch(directory);
    return;
  }
  final url = Uri.tryParse(_projectUrl);
  final local = const {'localhost', '127.0.0.1'}.contains(url?.host);
  if (url == null ||
      url.host.isEmpty ||
      (!local && url.scheme != 'https') ||
      !_publicKey.startsWith('sb_publishable_')) {
    runApp(
      const _StatusPage(
        'Supabase configuration is missing. Set the project URL and publishable key before building.',
      ),
    );
    return;
  }
  final recovery =
      kIsWeb &&
      Uri.base.queryParameters['recovery'] == '1' &&
      Uri.base.queryParameters.containsKey('code');
  try {
    final supabase = await Supabase.initialize(
      url: _projectUrl,
      publishableKey: _publicKey,
      // Explicit OAuth failures have no session to exchange. Let the gate
      // display the error once without a second auth event rebuilding it.
      authOptions: FlutterAuthClientOptions(
        detectSessionInUri: !kIsWeb || !failedAuthRedirect(Uri.base),
      ),
      debug: false,
    );
    runApp(_SessionGate(prefs, supabase.client, recovery));
  } catch (_) {
    runApp(
      const _StatusPage(
        'Could not start Supabase. Check the project settings and reload.',
      ),
    );
  }
}

class _StatusPage extends StatelessWidget {
  final String text;
  final VoidCallback? retry, signOut;
  const _StatusPage(this.text, {this.retry, this.signOut});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: pine),
    home: Scaffold(
      backgroundColor: paper,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ethio-spots', style: display(30).copyWith(color: pine)),
              space,
              if (text.isEmpty)
                const CircularProgressIndicator()
              else
                Text(text, textAlign: TextAlign.center),
              if (retry != null) ...[
                space,
                FilledButton(onPressed: retry, child: const Text('Retry')),
              ],
              if (signOut != null)
                TextButton(onPressed: signOut, child: const Text('Sign out')),
            ],
          ),
        ),
      ),
    ),
  );
}

// Replace the entire navigator (including open editors and chats) on account change.
class _SessionGate extends StatefulWidget {
  const _SessionGate(this.prefs, this.client, this.recovery);
  final SharedPreferences prefs;
  final SupabaseClient client;
  final bool recovery;
  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  late final StreamSubscription<AuthState> events;
  Directory? _directory;
  Directory get directory => _directory!;
  bool loading = false, failed = false, recovery = false;
  bool signInFailed = false;
  @override
  void initState() {
    super.initState();
    recovery = widget.recovery && widget.client.auth.currentSession != null;
    load(signInFailed: kIsWeb && failedAuthRedirect(Uri.base));
    events = widget.client.auth.onAuthStateChange.listen(
      (event) {
        if (event.event == AuthChangeEvent.passwordRecovery) {
          recovery = true;
        } else if (event.event == AuthChangeEvent.signedOut) {
          recovery = false;
        } else if (directory.store!.userId ==
            widget.client.auth.currentUser?.id) {
          return;
        }
        load();
      },
      onError: (Object error) {
        if (!mounted) return;
        // Supabase also emits errors when exchanging an invalid code.
        if (widget.client.auth.currentSession == null) {
          recovery = false;
          load(signInFailed: true);
          return;
        }
        setState(() {
          failed = true;
          loading = false;
        });
      },
    );
  }

  void load({bool signInFailed = false}) async {
    _directory?.unwatchTalks();
    final store = SupabaseStore(widget.client);
    final d = Directory(widget.prefs, store: store);
    setState(() {
      this.signInFailed = signInFailed && store.userId == null;
      _directory = d;
      failed = false;
      loading = !recovery;
    });
    if (!loading) return;
    final ok = await d.refresh();
    if (!mounted || _directory != d) return;
    setState(() {
      failed = !ok;
      loading = false;
    });
    if (ok) _loadSearch(d);
  }

  @override
  void dispose() {
    _directory?.unwatchTalks();
    events.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const _StatusPage('');
    if (failed) {
      return _StatusPage(
        'Unable to load your directory. Check the connection and database setup.',
        retry: load,
        signOut: directory.needsSignIn ? null : directory.signOut,
      );
    }
    if (recovery) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: pine),
        home: Scaffold(
          body: SafeArea(
            child: PageList(width: 520, [
              _AccountForm(
                widget.client,
                onRecovered: () {
                  recovery = false;
                  load();
                },
              ),
              TextButton(
                onPressed: directory.signOut,
                child: const Text('Sign out'),
              ),
            ]),
          ),
        ),
      );
    }
    return EthioSpots(
      directory,
      key: ObjectKey(directory),
      signInFailed: signInFailed,
    );
  }
}

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.client, {this.onRecovered, this.initialError});
  final String? initialError;
  final SupabaseClient client;
  final VoidCallback? onRecovered;
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final email = TextEditingController(), password = TextEditingController();
  bool register = false, busy = false, hidden = true;
  bool startingGoogle = false;
  late String? error = widget.initialError;
  String? notice;
  bool get recovery => widget.onRecovered != null;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool reset = false, bool google = false}) async {
    if (busy) return;
    final address = email.text.trim();
    final auth = widget.client.auth;
    setState(() {
      busy = true;
      startingGoogle = google;
      error = null;
      notice = null;
    });
    try {
      if (google) {
        final available = await googleProviderEnabled(
          Uri.parse(_projectUrl),
          _publicKey,
        );
        if (!mounted) return;
        if (!available) {
          error =
              'Google sign-in is not enabled yet. Please use email for now.';
          return;
        }
        if (!await auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: _redirect(),
          queryParams: const {'prompt': 'select_account'},
        )) {
          error = 'Could not open Google sign-in.';
        }
      } else if (!recovery && !address.contains('@')) {
        error = 'Enter your email address.';
      } else if (reset) {
        await auth.resetPasswordForEmail(
          address,
          redirectTo: _redirect(recovery: true),
        );
        notice =
            'Check your email for a password reset link. Open it in this browser.';
      } else if (password.text.isEmpty ||
          ((register || recovery) && password.text.length < 8)) {
        error = register || recovery
            ? 'Use at least 8 characters.'
            : 'Enter your password.';
      } else if (recovery) {
        await auth.updateUser(UserAttributes(password: password.text));
        if (mounted) widget.onRecovered!();
      } else if (register) {
        final response = await auth.signUp(
          email: address,
          password: password.text,
          emailRedirectTo: _redirect(),
        );
        if (mounted && response.session == null) {
          password.clear();
          register = false;
          notice =
              'Check your email to confirm your account. Open the link in this browser.';
        }
      } else {
        await auth.signInWithPassword(email: address, password: password.text);
      }
    } on AuthException catch (e) {
      error = e.message;
    } catch (_) {
      error =
          'Could not connect. Check your internet connection and try again.';
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          startingGoogle = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = recovery
        ? 'Set new password'
        : register
        ? 'Create account'
        : 'Sign In';
    return Panel(
      AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              recovery
                  ? title
                  : register
                  ? 'Join Ethio-spots'
                  : 'Welcome back',
              style: display(26),
            ),
            space,
            if (!recovery) ...[
              if (_google && kIsWeb) ...[
                OutlinedButton.icon(
                  onPressed: busy ? null : () => submit(google: true),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xff1f1f1f),
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    side: const BorderSide(color: Color(0xff747775)),
                  ),
                  icon: startingGoogle
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: pine,
                          ),
                        )
                      : Image.asset(
                          'assets/google-sign-in.png',
                          width: 20,
                          height: 20,
                          excludeFromSemantics: true,
                        ),
                  label: const Text('Continue with Google'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      Expanded(child: Divider()),
                      gutter,
                      Text('or'),
                      gutter,
                      Expanded(child: Divider()),
                    ],
                  ),
                ),
              ],
              TextField(
                controller: email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              space,
            ],
            TextField(
              controller: password,
              enabled: !busy,
              obscureText: hidden,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => submit(),
              autofillHints: [
                register || recovery
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              decoration: InputDecoration(
                labelText: recovery ? 'New password' : 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: hidden ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => hidden = !hidden),
                  icon: Icon(
                    hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            if (!register && !recovery)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : () => submit(reset: true),
                  child: const Text('Forgot Password?'),
                ),
              ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (notice != null) Text(notice!, style: strong),
            space,
            FilledButton(
              onPressed: busy ? null : () => submit(),
              child: Text(busy && !startingGoogle ? 'Please wait…' : title),
            ),
            if (!recovery) ...[
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        register = !register;
                        error = null;
                        notice = null;
                        password.clear();
                      }),
                child: Text(
                  register ? 'Already registered? Sign In' : 'Sign Up',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


bool ensureSignedIn(BuildContext context, Directory d, String reason) {
  if (!d.needsSignIn) return true;
  open(
    context,
    SignInPage(client: d.store!.client, reason: reason),
  );
  return false;
}

class SignInPage extends StatelessWidget {
  final SupabaseClient client;
  final String reason, appBarTitle;
  final String? initialError;

  SignInPage({
    required this.client,
    this.reason = '',
    this.appBarTitle = 'Sign in',
    this.initialError,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: pageAppBar(context, title: Text(appBarTitle, style: strong)),
    body: SafeArea(
      child: PageList(width: 520, [
        if (reason.isNotEmpty) ...[
          Text(reason, style: strong.copyWith(fontSize: 15)),
          space,
        ],
        const Text(
          'One account works for both discovering places and running your own listings. You can keep browsing without signing in.',
        ),
        space,
        _AccountForm(client, initialError: initialError),
      ]),
    ),
  );
}
