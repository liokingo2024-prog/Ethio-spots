part of 'main.dart';

enum _Step { welcome, signIn, role, customer, owner1, owner2, owner3, success }

class _DaySlot {
  bool open;
  String from, to;
  _DaySlot(this.open, this.from, this.to);
}

String cleanTelegram(String raw) {
  var value = raw.trim();
  value = value.replaceFirst(
    RegExp(r'^(https?://)?(www\.)?t\.me/', caseSensitive: false),
    '',
  );
  if (value.startsWith('@')) value = value.substring(1);
  return value;
}

class OnboardingFlow extends StatefulWidget {
  final Directory data;
  final bool signInFailed;
  const OnboardingFlow(this.data, {super.key, this.signInFailed = false});
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  late _Step step = widget.data.store?.userId != null
      ? _Step.role
      : _Step.welcome;

  @override
  void initState() {
    super.initState();
    if (widget.signInFailed) {
      // Wait for the web view to receive focus before mounting the form.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          step = _Step.signIn;
          error =
              'Sign-in was cancelled or the link expired. Please try again.';
        });
      });
    }
  }

  String role = '';
  String? error;
  bool passwordVisible = false;
  String phoneError = '';
  String category = '';
  String photo = '';
  MapPoint? shopPin;
  MapPoint get mapCenter => shopPin ?? MapPoint.cityCenter;
  bool payTelebirr = true, payCbeBirr = true, payMPesa = false, payCash = true;

  final email = TextEditingController();
  final password = TextEditingController();
  final custName = TextEditingController();
  final custPhone = TextEditingController();
  final bizName = TextEditingController();
  final bizAbout = TextEditingController();
  final bizPhone = TextEditingController();
  bool paymentsChosen = false;
  final landmark = TextEditingController();
  final telegram = TextEditingController();

  final schedule = [
    _DaySlot(true, '08:00', '20:00'),
    _DaySlot(true, '08:00', '20:00'),
    _DaySlot(true, '08:00', '20:00'),
    _DaySlot(true, '08:00', '20:00'),
    _DaySlot(true, '08:00', '22:00'),
    _DaySlot(true, '09:00', '22:00'),
    _DaySlot(false, '10:00', '18:00'),
  ];

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    custName.dispose();
    custPhone.dispose();
    bizName.dispose();
    bizAbout.dispose();
    bizPhone.dispose();
    landmark.dispose();
    telegram.dispose();
    super.dispose();
  }

  void _back() {
    if (step == _Step.role && widget.data.online) {
      widget.data.signOut();
      return;
    }
    if (step == _Step.welcome || step == _Step.success) return;
    setState(() {
      error = null;
      if (step == _Step.signIn) {
        step = _Step.welcome;
      } else if (step == _Step.role) {
        step = _Step.signIn;
      } else if (step == _Step.customer || step == _Step.owner1) {
        step = _Step.role;
      } else if (step == _Step.owner2) {
        step = _Step.owner1;
      } else if (step == _Step.owner3) {
        step = _Step.owner2;
      }
    });
  }

  List<String> get selectedPayments => [
    if (payTelebirr) 'Telebirr',
    if (payCbeBirr) 'CBE Birr',
    if (payMPesa) 'M-Pesa',
    if (payCash) 'Cash',
  ];

  Future<void> draftListing() async {
    final existing = ListingDraft(
      name: bizName.text,
      description: bizAbout.text,
      area: landmark.text,
      phone: bizPhone.text,
      category: category.isEmpty
          ? ''
          : kotlinCategories.firstWhere((c) => c.first == category).last,
      payments: paymentsChosen ? selectedPayments : null,
    );
    final draft = await open<ListingDraft>(
      context,
      DraftPage(widget.data, existing),
    );
    if (!mounted || draft == null) return;
    setState(() {
      bizName.text = draft.name;
      bizAbout.text = draft.description;
      bizPhone.text = draft.phone;
      landmark.text = draft.area;
      if (draft.category.isNotEmpty) {
        category = kotlinCategories
            .firstWhere((c) => c.last == draft.category)
            .first;
      }
      final methods = draft.payments;
      if (methods != null) {
        payTelebirr = methods.contains('Telebirr');
        payCbeBirr = methods.contains('CBE Birr');
        payMPesa = methods.contains('M-Pesa');
        payCash = methods.contains('Cash');
      }
    });
  }

  void _finishOwner() {
    final d = widget.data;
    if (bizName.text.trim().isEmpty || bizAbout.text.trim().isEmpty) {
      setState(() => step = _Step.owner1);
      message(context, 'Add a business name and description first.');
      return;
    }
    final mapped = kotlinCategories.firstWhere(
      (c) => c[0] == category,
      orElse: () => kotlinCategories.first,
    )[1];
    final phone = bizPhone.text.trim().replaceAll(RegExp(r'[ -]'), '');
    if (phone.isNotEmpty && !d.isPhoneValid(phone)) {
      message(context, 'Use 9 digits starting with 7 or 9');
      return;
    }
    d.spots.add(
      Spot(
        DateTime.now().microsecondsSinceEpoch.toString(),
        bizName.text.trim(),
        mapped,
        'Addis Ababa',
        bizAbout.text.trim(),
        -1,
        image: photo,
        phone: phone,
        telegram: cleanTelegram(telegram.text),
        hours: [
          for (final slot in schedule)
            slot.open ? '${slot.from}–${slot.to}' : 'Closed',
        ],
        payments: selectedPayments,
        landmark: landmark.text.trim(),
        latitude: shopPin?.latitude,
        longitude: shopPin?.longitude,
        ownerName: d.accountName.isNotEmpty
            ? d.accountName
            : 'Shop Owner Account',
        owned: true,
        live: true,
      ),
    );
    d.role = 'owner';
    d.persist();
    setState(() => step = _Step.success);
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    switch (step) {
      case _Step.welcome:
        body = _welcome(context);
      case _Step.signIn:
        body = _signIn(context);
      case _Step.role:
        body = _role(context);
      case _Step.customer:
        body = _customer(context);
      case _Step.owner1:
        body = _owner1(context);
      case _Step.owner2:
        body = _owner2(context);
      case _Step.owner3:
        body = _owner3(context);
      case _Step.success:
        body = _success(context);
    }
    return PopScope(
      canPop: step == _Step.welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: body,
    );
  }

  Widget _page({
    required String title,
    String? subtitle,
    bool showBack = true,
    required List<Widget> children,
  }) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              children: [
                Row(
                  children: [
                    if (showBack)
                      IconButton(
                        tooltip: t(d, 'btnBack'),
                        onPressed: _back,
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      const SizedBox(width: 8),
                    const Spacer(),
                    const CircleAvatar(
                      radius: 14,
                      backgroundColor: pine,
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: gold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Ethio-spots',
                      style: display(18).copyWith(color: scheme.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(title, style: display(30)),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final d = widget.data;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/highlands.jpg',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) =>
                const ColoredBox(color: Color(0xff0c3a2d)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66102e25),
                  Color(0xcc081f19),
                  Color(0xff081f19),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(26, 40, 26, 40),
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: gold,
                          child: Icon(
                            Icons.location_on_rounded,
                            size: 24,
                            color: pine,
                          ),
                        ),
                        gutter,
                        Text(
                          'Ethio-spots',
                          style: display(24).copyWith(color: paper),
                        ),
                      ],
                    ),
                    const SizedBox(height: 48),
                    Text(
                      t(d, 'welcomeTitle'),
                      style: display(38).copyWith(color: paper),
                    ),
                    space,
                    Text(
                      t(d, 'welcomeSubtitle'),
                      style: TextStyle(
                        color: paper.withValues(alpha: .8),
                        fontSize: 16,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 36),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: const Color(0xff192819),
                          minimumSize: const Size(48, 56),
                        ),
                        onPressed: () => setState(() => step = _Step.signIn),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: Text(t(d, 'getStarted')),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Icon(
                          d.online
                              ? Icons.lock_outline_rounded
                              : Icons.offline_bolt_outlined,
                          size: 16,
                          color: gold,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            d.online
                                ? 'Secure sign-in with Supabase'
                                : t(d, 'offlineModeLabel'),
                            style: TextStyle(
                              color: paper.withValues(alpha: .65),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _signIn(BuildContext context) {
    final d = widget.data;
    if (d.online) {
      return _page(
        title: t(d, 'welcomeTitle'),
        children: [_AccountForm(d.store!.client, initialError: error)],
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return _page(
      title: t(d, 'welcomeTitle'),
      subtitle: 'HERITAGE & DISCOVERY',
      children: [
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Welcome back', style: display(26)),
              const SizedBox(height: 4),
              const Text('Access your discovery portal'),
              space,
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              space,
              TextField(
                controller: password,
                obscureText: !passwordVisible,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: passwordVisible
                        ? 'Hide password'
                        : 'Show password',
                    onPressed: () =>
                        setState(() => passwordVisible = !passwordVisible),
                    icon: Icon(
                      passwordVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => message(
                    context,
                    'Password reset is not available in this local demo.',
                  ),
                  child: const Text('Forgot Password?'),
                ),
              ),
              if (error != null) ...[
                Text(
                  error!,
                  style: TextStyle(
                    color: scheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton(
                onPressed: () {
                  if (email.text.trim().isEmpty || password.text.isEmpty) {
                    setState(
                      () =>
                          error = 'Enter your email and password to continue.',
                    );
                    return;
                  }
                  setState(() {
                    error = null;
                    step = _Step.role;
                  });
                },
                child: const Text('Sign In'),
              ),
              space,
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('OR', style: label),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              space,
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  error = null;
                  step = _Step.role;
                }),
                icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
                label: const Text('Continue with Google'),
              ),
              space,
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('New to the community? '),
                  TextButton(
                    onPressed: () => setState(() {
                      error = null;
                      step = _Step.role;
                    }),
                    child: const Text('Sign Up'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _role(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    Widget card(String value, IconData icon, String title, String desc) {
      final selected = role == value;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => setState(() => role = value),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: .5),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: selected
                      ? scheme.primary
                      : scheme.primary.withValues(alpha: .12),
                  foregroundColor: selected ? scheme.onPrimary : scheme.primary,
                  child: Icon(icon),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: strong.copyWith(fontSize: 17)),
                      const SizedBox(height: 4),
                      Text(
                        desc,
                        style: TextStyle(
                          height: 1.45,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: scheme.primary),
              ],
            ),
          ),
        ),
      );
    }

    return _page(
      title: t(d, 'selectRoleTitle'),
      subtitle: t(d, 'selectRoleSubtitle'),
      children: [
        card(
          'customer',
          Icons.explore_outlined,
          t(d, 'roleCustomerTitle'),
          t(d, 'roleCustomerDesc'),
        ),
        card(
          'owner',
          Icons.storefront_outlined,
          d.online ? 'Business owner or provider' : t(d, 'roleOwnerTitle'),
          d.online
              ? 'List a physical shop or a service, set prices and manage customer reviews.'
              : t(d, 'roleOwnerDesc'),
        ),
        space,
        FilledButton(
          onPressed: role.isEmpty
              ? null
              : () {
                  if (d.online && role == 'owner') {
                    d.completeProfile('owner');
                    return;
                  }
                  setState(() {
                    error = null;
                    step = role == 'owner' ? _Step.owner1 : _Step.customer;
                  });
                },
          child: Text(t(d, 'btnContinue')),
        ),
      ],
    );
  }

  Widget _customer(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    return _page(
      title: t(d, 'customerSetupTitle'),
      subtitle: t(d, 'customerSetupSubtitle'),
      children: [
        TextField(
          controller: custName,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: t(d, 'fullNameLabel'),
            hintText: t(d, 'fullNamePlaceholder'),
          ),
        ),
        space,
        TextField(
          controller: custPhone,
          keyboardType: TextInputType.phone,
          onChanged: (_) {
            if (phoneError.isNotEmpty) setState(() => phoneError = '');
          },
          decoration: InputDecoration(
            labelText: t(d, 'phoneLabel'),
            hintText: t(d, 'phonePlaceholder'),
            prefixText: '+251 ',
            errorText: phoneError.isEmpty ? null : phoneError,
            errorMaxLines: 3,
          ),
        ),
        space,
        if (!d.online)
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.my_location_rounded, color: scheme.primary),
                    gutter,
                    Expanded(
                      child: Text(
                        t(d, 'locationRationaleTitle'),
                        style: strong,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  t(d, 'locationRationaleDesc'),
                  style: const TextStyle(height: 1.5),
                ),
                space,
                if (d.locationGranted)
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: scheme.primary),
                      gutter,
                      const Expanded(
                        child: Text(
                          'Location permission granted',
                          style: strong,
                        ),
                      ),
                    ],
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: () {
                      d.locationGranted = true;
                      d.persist();
                    },
                    icon: const Icon(Icons.location_searching_rounded),
                    label: Text(t(d, 'btnGrantLocation')),
                  ),
              ],
            ),
          ),
        space,
        FilledButton(
          onPressed: () {
            if (custName.text.trim().isEmpty) {
              message(context, 'Enter your full name.');
              return;
            }
            if (!d.isPhoneValid(custPhone.text)) {
              setState(() => phoneError = t(d, 'phoneValidationErr'));
              return;
            }
            if (!d.online && !d.locationGranted) {
              message(context, 'Grant location permission to continue.');
              return;
            }
            d.completeProfile(
              'customer',
              name: custName.text.trim(),
              phone: custPhone.text.replaceAll(RegExp(r'[ -]'), '').trim(),
            );
          },
          child: Text(t(d, 'btnContinue')),
        ),
      ],
    );
  }

  Widget _owner1(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    return _page(
      title: t(d, 'ownerStep1Title'),
      subtitle: t(d, 'ownerStep1Subtitle'),
      children: [
        DraftButton(d, draftListing),
        space,
        TextField(
          controller: bizName,
          decoration: InputDecoration(
            labelText: t(d, 'businessNameLabel'),
            hintText: t(d, 'businessNamePlaceholder'),
          ),
        ),
        space,
        TextField(
          controller: bizAbout,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: t(d, 'descriptionLabel'),
            hintText: t(d, 'descriptionPlaceholder'),
            alignLabelWithHint: true,
          ),
        ),
        space,
        DropdownButtonFormField<String>(
          key: ValueKey(category),
          initialValue: category.isEmpty ? null : category,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t(d, 'categoryLabel'),
            hintText: t(d, 'categoryPlaceholder'),
          ),
          items: [
            for (final c in kotlinCategories)
              DropdownMenuItem(value: c[0], child: Text(c[0])),
          ],
          onChanged: (v) => setState(() => category = v ?? ''),
        ),
        space,
        Text(t(d, 'storefrontPhotoTitle'), style: strong),
        const SizedBox(height: 8),
        if (photo.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.memory(
              base64Decode(photo),
              height: 170,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 10),
        ],
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            final picked = await pickPhoto(context);
            if (picked != null && mounted) setState(() => photo = picked);
          },
          child: Container(
            height: photo.isEmpty ? 120 : 56,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outline.withValues(alpha: .5)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  photo.isEmpty
                      ? Icons.add_a_photo_outlined
                      : Icons.photo_library_outlined,
                  color: scheme.primary,
                ),
                if (photo.isEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    t(d, 'storefrontPhotoPlaceholder'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13),
                  ),
                ] else ...[
                  const SizedBox(height: 4),
                  const Text('Change photo', style: TextStyle(fontSize: 13)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () {
            if (bizName.text.trim().isEmpty ||
                bizAbout.text.trim().isEmpty ||
                category.isEmpty) {
              message(
                context,
                'Add a business name, description and category.',
              );
              return;
            }
            setState(() => step = _Step.owner2);
          },
          child: Text(t(d, 'btnContinue')),
        ),
      ],
    );
  }

  Widget _owner2(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    Future<void> changeTime(int day, bool opening) async {
      final current = opening ? schedule[day].from : schedule[day].to;
      final parts = current.split(':').map(int.parse).toList();
      final result = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
      );
      if (!mounted || result == null) return;
      final value =
          '${result.hour.toString().padLeft(2, '0')}:${result.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (opening) {
          schedule[day].from = value;
        } else {
          schedule[day].to = value;
        }
      });
    }

    Widget payment(String label, bool value, ValueChanged<bool> set) =>
        FilterChip(
          label: Text(label),
          selected: value,
          onSelected: (v) => setState(() {
            paymentsChosen = true;
            set(v);
          }),
        );

    return _page(
      title: t(d, 'ownerStep2Title'),
      subtitle: t(d, 'ownerStep2Subtitle'),
      children: [
        Text(t(d, 'weeklyScheduleTitle'), style: strong),
        const SizedBox(height: 8),
        for (int i = 0; i < 7; i++)
          Panel(
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dayLabels[i][d.language], style: strong),
                          Text(
                            schedule[i].open ? 'Operational' : 'Rest Day',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      schedule[i].open
                          ? t(d, 'openStatus')
                          : t(d, 'closedStatus'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: schedule[i].open
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    Switch(
                      value: schedule[i].open,
                      onChanged: (v) => setState(() => schedule[i].open = v),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: schedule[i].open
                            ? () => changeTime(i, true)
                            : null,
                        child: Text(
                          '${t(d, 'openStatus')}  ${schedule[i].open ? schedule[i].from : '00:00'}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text('to'),
                    ),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: schedule[i].open
                            ? () => changeTime(i, false)
                            : null,
                        child: Text(
                          '${t(d, 'closedStatus')}  ${schedule[i].open ? schedule[i].to : '00:00'}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        space,
        Text(t(d, 'paymentMethodsTitle'), style: strong),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            payment('Telebirr', payTelebirr, (v) => payTelebirr = v),
            payment('CBE Birr', payCbeBirr, (v) => payCbeBirr = v),
            payment('M-Pesa', payMPesa, (v) => payMPesa = v),
            payment('Cash', payCash, (v) => payCash = v),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => setState(() => step = _Step.owner3),
          child: Text(t(d, 'btnContinue')),
        ),
      ],
    );
  }

  Widget _owner3(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    return _page(
      title: t(d, 'ownerStep3Title'),
      subtitle: t(d, 'ownerStep3Subtitle'),
      children: [
        Text(t(d, 'mapTitle'), style: strong.copyWith(fontSize: 13)),
        const SizedBox(height: 8),
        Container(
          height: 260,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .5),
            ),
          ),
          child: MapView(
            latitude: mapCenter.latitude,
            longitude: mapCenter.longitude,
            height: 260,
            zoom: 13,
            pickable: true,
            showPin: shopPin != null,
            onPick: (p) => setState(() => shopPin = p),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(Icons.location_on_outlined, size: 16, color: scheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                shopPin?.label ?? t(d, 'mapDesc'),
                style: strong.copyWith(fontSize: 12, color: scheme.primary),
              ),
            ),
          ],
        ),
        space,
        TextField(
          controller: landmark,
          decoration: InputDecoration(
            labelText: t(d, 'landmarkLabel'),
            hintText: t(d, 'landmarkPlaceholder'),
          ),
        ),
        space,
        TextField(
          controller: telegram,
          decoration: InputDecoration(
            labelText: t(d, 'telegramLabel'),
            hintText: t(d, 'telegramPlaceholder'),
          ),
        ),
        space,
        TextField(
          controller: bizPhone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: d.tr(
              'Shop phone (optional)',
              'የሱቅ ስልክ (አማራጭ)',
              'Bilbila suuqii (filannoo)',
            ),
            prefixText: '+251 ',
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _finishOwner,
          icon: const Icon(Icons.cloud_upload_outlined),
          label: Text(t(d, 'btnCompleteSync')),
        ),
      ],
    );
  }

  Widget _success(BuildContext context) {
    final d = widget.data;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(26),
              children: [
                const Icon(Icons.check_circle_rounded, size: 84, color: gold),
                const SizedBox(height: 20),
                Text(
                  t(d, 'syncSuccessTitle'),
                  textAlign: TextAlign.center,
                  style: display(28),
                ),
                space,
                Text(
                  t(d, 'syncSuccessMessage'),
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.5, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: () {
                    d.onboarded = true;
                    d.landingTab = 2;
                    d.persist();
                  },
                  child: Text(t(d, 'btnContinue')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
