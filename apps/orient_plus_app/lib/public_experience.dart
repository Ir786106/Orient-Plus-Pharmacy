import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:orient_core/orient_core.dart';
import 'package:orient_design_system/orient_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'experience_art.dart';
import 'premium_auth.dart';

const onboardingKey = 'orient.public.onboarding.v1';

enum _Surface {
  loading,
  startupError,
  onboarding,
  welcome,
  landing,
  roles,
  login,
  signup,
}

/// Only presentation preferences are persisted. No tokens or passwords.
class PublicJourney extends StatefulWidget {
  const PublicJourney({
    super.key,
    required this.rolePicker,
    required this.onCustomer,
  });
  final Widget Function(VoidCallback back) rolePicker;
  final VoidCallback onCustomer;
  @override
  State<PublicJourney> createState() => _PublicJourneyState();
}

class _PublicJourneyState extends State<PublicJourney> {
  _Surface surface = _Surface.loading;
  bool urdu = false;
  bool guest = false;
  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    if (kIsWeb) {
      go(_Surface.landing);
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 8),
      );
      if (mounted && surface == _Surface.loading) {
        setState(
          () => surface = (prefs.getBool(onboardingKey) ?? false)
              ? _Surface.login
              : _Surface.onboarding,
        );
      }
    } catch (_) {
      if (mounted && surface == _Surface.loading) go(_Surface.startupError);
    }
  }

  void go(_Surface next) => setState(() => surface = next);

  Future<void> complete([_Surface next = _Surface.welcome]) async {
    go(next);
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 8),
      );
      await prefs.setBool(onboardingKey, true);
    } catch (_) {
      // A failed non-sensitive preference write never blocks navigation.
    }
  }

  @override
  Widget build(BuildContext context) => switch (surface) {
    _Surface.loading => const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OrientBrand(),
            SizedBox(height: 12),
            Text('Your pharmacy, connected.'),
            SizedBox(height: 24),
            CircularProgressIndicator(
              semanticsLabel: 'Checking startup preferences',
            ),
          ],
        ),
      ),
    ),
    _Surface.startupError => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OrientBrand(),
              const SizedBox(height: 20),
              const Text('Startup preferences unavailable. Try again.'),
              FilledButton(
                onPressed: () {
                  go(_Surface.loading);
                  initialize();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    ),
    _Surface.onboarding => CareOnboarding(
      urdu: urdu,
      onLanguage: () => setState(() => urdu = !urdu),
      onComplete: () => complete(),
      onLogin: () => complete(_Surface.login),
    ),
    _Surface.welcome => CareWelcome(
      urdu: urdu,
      onLanguage: () => setState(() => urdu = !urdu),
      onLogin: () => go(_Surface.login),
      onSignup: () => go(_Surface.signup),
      onGuest: () {
        guest = true;
        go(_Surface.landing);
      },
      onDemo: () {
        guest = false;
        go(_Surface.roles);
      },
    ),
    _Surface.landing => PublicLanding(
      showDemoActions: !guest,
      onOnboarding: () => go(_Surface.onboarding),
      onRoles: () => go(_Surface.roles),
      onLogin: () => go(_Surface.login),
      onSignup: () => go(_Surface.signup),
      onCustomer: widget.onCustomer,
    ),
    _Surface.roles => widget.rolePicker(() => go(_Surface.welcome)),
    _Surface.login || _Surface.signup => PremiumAuthPage(
      key: ValueKey(surface),
      initialView: surface == _Surface.signup
          ? AuthView.signup
          : AuthView.login,
      onBack: () => go(_Surface.welcome),
    ),
  };
}

class _Intro {
  const _Intro(this.title, this.body, this.urTitle, this.urBody, this.scene);
  final String title, body, urTitle, urBody;
  final CareScene scene;
}

const _slides = [
  _Intro(
    'Find Medicines Easily',
    'Find medicines and pharmacy essentials in one convenient place.',
    'صحت کی سہولت آپ کے قریب',
    'ادویات اور ضروری اشیاء ایک جگہ تلاش کریں۔',
    CareScene.pharmacy,
  ),
  _Intro(
    'Upload Your Prescription',
    'Preview pharmacist-reviewed prescription submission. Secure upload and AI extraction are not live.',
    'اپنا نسخہ اپ لوڈ کریں',
    'محفوظ اپ لوڈ اور فارماسسٹ کی تصدیق ابھی تیاری میں ہیں۔',
    CareScene.prescription,
  ),
  _Intro(
    'Medicines at Your Doorstep',
    'Explore planned delivery or pharmacy pickup. Live fulfillment is not yet available.',
    'آپ کی ادویات، آپ تک',
    'ڈیلیوری کا نظام ابھی تیاری میں ہے۔',
    CareScene.delivery,
  ),
];

class CareOnboarding extends StatefulWidget {
  const CareOnboarding({
    super.key,
    required this.urdu,
    required this.onLanguage,
    required this.onComplete,
    required this.onLogin,
  });
  final bool urdu;
  final VoidCallback onLanguage, onComplete, onLogin;
  @override
  State<CareOnboarding> createState() => _CareOnboardingState();
}

class _CareOnboardingState extends State<CareOnboarding> {
  final pages = PageController();
  int index = 0;
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void move(int target) {
    if (MediaQuery.of(context).disableAnimations) {
      pages.jumpToPage(target);
    } else {
      pages.animateToPage(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String tr(String en, String ur) => widget.urdu ? ur : en;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: widget.urdu ? TextDirection.rtl : TextDirection.ltr,
    child: Scaffold(
      appBar: AppBar(
        title: const OrientBrand(),
        actions: [
          TextButton(
            onPressed: widget.onLanguage,
            child: Text(tr('اردو', 'English')),
          ),
          TextButton(
            onPressed: widget.onComplete,
            child: Text(tr('Skip', 'چھوڑ دیں')),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: pages,
                itemCount: _slides.length,
                onPageChanged: (value) => setState(() => index = value),
                itemBuilder: (context, i) {
                  final slide = _slides[i];
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 860;
                      final copy = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr(slide.title, slide.urTitle),
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            tr(slide.body, slide.urBody),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            tr('Development preview', 'ترقیاتی ڈیمو'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(wide ? 36 : 20),
                            child: wide
                                ? Row(
                                    children: [
                                      Expanded(
                                        flex: 52,
                                        child: CareArt(scene: slide.scene),
                                      ),
                                      const SizedBox(width: 40),
                                      Expanded(flex: 48, child: copy),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Center(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 420,
                                          ),
                                          child: CareArt(scene: slide.scene),
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      copy,
                                    ],
                                  ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: 'Page ${index + 1} of ${_slides.length}',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          AnimatedContainer(
                            duration: MediaQuery.of(context).disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: i == index ? 28 : 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: i == index
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      if (index > 0)
                        OutlinedButton(
                          onPressed: () => move(index - 1),
                          child: Text(tr('Back', 'واپس')),
                        ),
                      FilledButton(
                        onPressed: index == _slides.length - 1
                            ? widget.onComplete
                            : () => move(index + 1),
                        child: Text(
                          index == _slides.length - 1
                              ? tr('Get started', 'شروع کریں')
                              : tr('Next', 'اگلا'),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onLogin,
                        child: Text(tr('Log in', 'لاگ ان')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// AU05 is deliberately outside the onboarding PageView.
class CareWelcome extends StatelessWidget {
  const CareWelcome({
    super.key,
    required this.urdu,
    required this.onLanguage,
    required this.onLogin,
    required this.onSignup,
    required this.onGuest,
    this.onDemo,
  });
  final bool urdu;
  final VoidCallback onLanguage, onLogin, onSignup, onGuest;
  final VoidCallback? onDemo;

  String tr(String english, String urduText) => urdu ? urduText : english;

  void showNotice(BuildContext context, bool privacy) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        privacy
            ? tr('Privacy preview', 'رازداری')
            : tr('Terms preview', 'شرائط'),
      ),
      content: Text(
        tr(
          'This demonstration uses fictional information only. Do not enter real health information or credentials. Production policies are not yet approved.',
          'صرف فرضی معلومات استعمال کریں۔ حقیقی صحت کی معلومات یا پاس ورڈ درج نہ کریں۔',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Close', 'بند کریں')),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
    child: Scaffold(
      appBar: AppBar(
        title: const OrientBrand(),
        actions: [
          TextButton(onPressed: onLanguage, child: Text(tr('اردو', 'English'))),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 860;
            final copy = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr(
                    'Welcome to Orient Plus Pharmacy',
                    'اورینٹ پلس فارمیسی میں خوش آمدید',
                  ),
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Text(
                  tr(
                    'Your medicines, prescriptions and pharmacy services in one convenient place.',
                    'ادویات، نسخے اور فارمیسی خدمات ایک جگہ۔',
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onLogin,
                  child: Text(tr('Sign in', 'لاگ ان')),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onSignup,
                  child: Text(
                    tr('Create customer account', 'کسٹمر اکاؤنٹ بنائیں'),
                  ),
                ),
                TextButton(
                  onPressed: onGuest,
                  child: Text(tr('Browse as guest', 'بطور مہمان دیکھیں')),
                ),
                if (onDemo != null) ...[
                  const Divider(height: 24),
                  Text(
                    tr(
                      'Synthetic demonstration only; not authenticated access.',
                      'صرف فرضی ڈیمو، حقیقی رسائی نہیں۔',
                    ),
                  ),
                  TextButton(
                    onPressed: onDemo,
                    child: Text(
                      tr('Explore demo workspaces', 'ڈیمو ورک اسپیس دیکھیں'),
                    ),
                  ),
                ],
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => showNotice(context, false),
                      child: Text(tr('Terms', 'شرائط')),
                    ),
                    TextButton(
                      onPressed: () => showNotice(context, true),
                      child: Text(tr('Privacy', 'رازداری')),
                    ),
                  ],
                ),
              ],
            );
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(wide ? 36 : 20),
                  child: wide
                      ? Row(
                          children: [
                            const Expanded(
                              flex: 52,
                              child: CareArt(scene: CareScene.pharmacy),
                            ),
                            const SizedBox(width: 40),
                            Expanded(flex: 48, child: copy),
                          ],
                        )
                      : Column(
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 360),
                              child: const CareArt(scene: CareScene.pharmacy),
                            ),
                            const SizedBox(height: 24),
                            copy,
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class PublicLanding extends StatefulWidget {
  const PublicLanding({
    super.key,
    required this.onRoles,
    required this.onCustomer,
    required this.onLogin,
    required this.onSignup,
    required this.onOnboarding,
    this.showDemoActions = true,
  });
  final bool showDemoActions;
  final VoidCallback onRoles, onCustomer, onLogin, onSignup, onOnboarding;
  @override
  State<PublicLanding> createState() => _PublicLandingState();
}

class _PublicLandingState extends State<PublicLanding> {
  final catalogueKey = GlobalKey(),
      processKey = GlobalKey(),
      servicesKey = GlobalKey(),
      infoKey = GlobalKey();
  String query = '', category = '';
  final products = const DemoCatalogRepository().products();

  void reveal(GlobalKey key) {
    final target = key.currentContext;
    if (target != null)
      Scrollable.ensureVisible(
        target,
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme;
    final categories = products.map((p) => p.category).toSet().toList()..sort();
    final visible = searchCatalog(
      products,
      query,
    ).where((p) => category.isEmpty || p.category == category).toList();
    final hero = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Health. Our Priority.',
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Discover our pharmacy experience: browse essentials, preview a prescription workflow and explore your workspace.',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => reveal(catalogueKey),
              icon: const Icon(Icons.search),
              label: const Text('Explore medicines'),
            ),
            if (widget.showDemoActions)
              OutlinedButton.icon(
                onPressed: widget.onCustomer,
                icon: const Icon(Icons.medical_services_outlined),
                label: const Text('Customer demo'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Synthetic demonstration only. No real orders, uploads, payments or dispensing.',
          style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: const OrientBrand(),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Navigation',
            onSelected: (value) {
              switch (value) {
                case 'catalogue':
                  reveal(catalogueKey);
                case 'process':
                  reveal(processKey);
                case 'services':
                  reveal(servicesKey);
                case 'about':
                  reveal(infoKey);
                case 'onboarding':
                  widget.onOnboarding();
                case 'signup':
                  widget.onSignup();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'catalogue',
                child: Text('Medicines and categories'),
              ),
              PopupMenuItem(value: 'process', child: Text('How it works')),
              PopupMenuItem(value: 'services', child: Text('Services')),
              PopupMenuItem(value: 'about', child: Text('About and FAQ')),
              PopupMenuItem(
                value: 'onboarding',
                child: Text('View onboarding'),
              ),
              PopupMenuItem(value: 'signup', child: Text('Create account')),
            ],
          ),
          TextButton(onPressed: widget.onLogin, child: const Text('Sign in')),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1260),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) => Container(
                      padding: EdgeInsets.all(
                        constraints.maxWidth >= 820 ? 32 : 20,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: constraints.maxWidth >= 820
                          ? Row(
                              children: [
                                Expanded(child: hero),
                                const SizedBox(width: 28),
                                const Expanded(
                                  child: CareArt(scene: CareScene.pharmacy),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const CareArt(scene: CareScene.pharmacy),
                                const SizedBox(height: 20),
                                hero,
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (widget.showDemoActions)
                    OutlinedButton.icon(
                      onPressed: widget.onRoles,
                      icon: const Icon(Icons.badge_outlined),
                      label: const Text('Explore demo workspaces'),
                    ),
                  const SizedBox(height: 36),
                  Text(
                    'Explore the sample catalogue',
                    key: catalogueKey,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Fictional items and sample prices from the existing demo repository. Not a live pharmacy catalogue.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: const InputDecoration(
                      labelText: 'Search sample medicines',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: category.isEmpty,
                        onSelected: (_) => setState(() => category = ''),
                      ),
                      for (final c in categories)
                        ChoiceChip(
                          label: Text(c),
                          selected: c == category,
                          onSelected: (_) => setState(() => category = c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (visible.isEmpty)
                    const OrientEmpty(label: 'No matching sample products.'),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 960
                          ? 4
                          : constraints.maxWidth >= 620
                          ? 2
                          : 1;
                      final width =
                          (constraints.maxWidth - (columns - 1) * 12) / columns;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final p in visible)
                            SizedBox(
                              width: width,
                              child: OrientPanel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      height: 100,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: scheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        p.requiresPrescription
                                            ? Icons.description_outlined
                                            : Icons.medical_services_outlined,
                                        size: 42,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      p.name,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    Text(p.category),
                                    Text(
                                      'Sample: ${formatPkr(p.priceMinor)}',
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    if (p.requiresPrescription)
                                      const Text(
                                        'Prescription verification required',
                                      ),
                                    const SizedBox(height: 10),
                                    OutlinedButton(
                                      onPressed: () => showDialog<void>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: Text(p.name),
                                          content: Text(
                                            'Synthetic sample. ${p.requiresPrescription ? 'Pharmacist verification is required; no live fulfillment.' : 'Sign in is required for private account features.'}',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Close'),
                                            ),
                                            if (widget.showDemoActions)
                                              FilledButton(
                                                onPressed: () {
                                                  Navigator.pop(context);
                                                  widget.onCustomer();
                                                },
                                                child: const Text(
                                                  'Open customer demo',
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      child: const Text('View details'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 36),
                  Text(
                    'How it works',
                    key: processKey,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  for (final step in const [
                    (
                      Icons.search,
                      'Find essentials',
                      'Search the synthetic catalogue.',
                    ),
                    (
                      Icons.document_scanner_outlined,
                      'Prescription review',
                      'Secure document submission and human review are planned.',
                    ),
                    (
                      Icons.shopping_bag_outlined,
                      'Checkout',
                      'Demo cart only; real payments and checkout are disabled.',
                    ),
                    (
                      Icons.local_shipping_outlined,
                      'Delivery',
                      'Live tracking and service areas are not configured.',
                    ),
                  ])
                    OrientPanel(
                      child: ListTile(
                        leading: Icon(step.$1, color: scheme.primary),
                        title: Text(step.$2),
                        subtitle: Text(step.$3),
                      ),
                    ),
                  const SizedBox(height: 28),
                  OrientPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Prescription intelligence',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'OrientRx-LM is under development. AI never approves prescriptions or replaces a qualified pharmacist. Do not upload private documents to this demo.',
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: widget.onOnboarding,
                          child: const Text('Preview the experience'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Delivery and payment services',
                    key: servicesKey,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const _ServicePreview(),
                  const SizedBox(height: 32),
                  Text(
                    'About Orient Plus Pharmacy',
                    key: infoKey,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'One unified pharmacy application, with dedicated workspaces and a planned secure ordering ecosystem. Payments (COD, Raast, cards and wallets) are not available in the preview.',
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Frequently asked questions',
                    style: theme.textTheme.titleLarge,
                  ),
                  for (final faq in const [
                    (
                      'Can I place a real order?',
                      'No. Products and carts shown here are synthetic.',
                    ),
                    (
                      'Can I upload a prescription?',
                      'Not in this preview. Secure upload and pharmacist review must be verified before enablement.',
                    ),
                    (
                      'Can I create an account?',
                      'Public registration and Google linking remain unavailable until identity provisioning is verified.',
                    ),
                    (
                      'Are payments or refunds available?',
                      'No real payment or refund operations are connected.',
                    ),
                    (
                      'Where can I install the app?',
                      'Use verified development artifacts from the project GitHub repository. Public releases must pass authorization and checksum verification.',
                    ),
                    (
                      'How is privacy protected?',
                      'Do not enter private data in the demo. Production privacy and support policies require business approval.',
                    ),
                  ])
                    ExpansionTile(
                      title: Text(faq.$1),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Text(faq.$2),
                        ),
                      ],
                    ),
                  const Divider(height: 40),
                  const OrientBrand(),
                  const SizedBox(height: 8),
                  const Text(
                    'Public preview · Pakistan · PKR · Contact and delivery details not configured',
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Read-only capability preview; never initiates payment or delivery.
class _ServicePreview extends StatelessWidget {
  const _ServicePreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrientPanel(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final content = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delivery preview', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Live fulfillment and tracking are unavailable. Service areas are not configured.',
                  ),
                  const SizedBox(height: 12),
                  for (final step in const [
                    (Icons.fact_check_outlined, 'Pharmacy review'),
                    (Icons.receipt_long_outlined, 'Order confirmation'),
                    (Icons.local_shipping_outlined, 'Dispatch'),
                    (Icons.home_outlined, 'Delivery'),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(step.$1),
                      title: Text(step.$2),
                      subtitle: const Text('Planned'),
                    ),
                ],
              );
              return constraints.maxWidth >= 680
                  ? Row(
                      children: [
                        const Expanded(
                          child: CareArt(scene: CareScene.delivery),
                        ),
                        const SizedBox(width: 28),
                        Expanded(child: content),
                      ],
                    )
                  : Column(
                      children: [
                        const CareArt(scene: CareScene.delivery),
                        const SizedBox(height: 16),
                        content,
                      ],
                    );
            },
          ),
        ),
        const SizedBox(height: 18),
        Text('Payment methods', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('All methods below are unavailable for real transactions.'),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 560
                ? 2
                : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final method in const [
                  (Icons.payments_outlined, 'Cash on Delivery', 'Planned'),
                  (Icons.qr_code_2, 'Raast', 'Merchant verification pending'),
                  (
                    Icons.account_balance_outlined,
                    'Bank transfer',
                    'Merchant verification pending',
                  ),
                  (
                    Icons.account_balance_wallet_outlined,
                    'JazzCash',
                    'Not configured',
                  ),
                  (
                    Icons.account_balance_wallet_outlined,
                    'Easypaisa',
                    'Not configured',
                  ),
                  (
                    Icons.credit_card_outlined,
                    'Debit and credit cards',
                    'Not configured',
                  ),
                ])
                  SizedBox(
                    width: width,
                    child: OrientPanel(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(method.$1),
                        title: Text(method.$2),
                        subtitle: Text(method.$3),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
