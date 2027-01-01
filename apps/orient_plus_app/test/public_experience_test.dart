import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orient_plus_app/app.dart';
import 'package:orient_plus_app/connected.dart';
import 'package:orient_plus_app/premium_auth.dart';
import 'package:orient_plus_app/public_experience.dart';
import 'package:orient_core/backend.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestAuth implements AuthGateway {
  int attempts = 0;
  final resets = <String>[];
  @override
  AuthIdentity? get currentIdentity => null;
  @override
  Stream<AuthIdentity?> get changes => const Stream.empty();
  @override
  Future<AuthIdentity?> signIn(String email, String password) async {
    attempts++;
    return null;
  }

  @override
  Future<void> requestPasswordReset(String email) async => resets.add(email);
  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('connected onboarding guest fails closed without demo fallback', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = TestAuth();
    await tester.pumpWidget(
      MaterialApp(
        home: ConnectedEntry(gateway: gateway, label: 'Local test'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Find Medicines Easily'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Explore demo workspaces'), findsNothing);
    await tester.ensureVisible(find.text('Browse as guest'));
    await tester.tap(find.text('Browse as guest'));
    await tester.pumpAndSettle();
    expect(find.text('Public catalogue unavailable'), findsOneWidget);
    expect(gateway.attempts, 0);
  });
  testWidgets('unverified staff assurance presents no privileged workspace', (
    tester,
  ) async {
    var signedOut = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaffAssuranceGate(onSignOut: () => signedOut = true),
        ),
      ),
    );
    expect(find.text('Staff verification required'), findsOneWidget);
    expect(find.byType(ConnectedStaffRead), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Sign out and return to login'));
    expect(signedOut, true);
  });
  testWidgets(
    'three onboarding pages, separate welcome and returning sign in',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const UnifiedDemoApp());
      await tester.pumpAndSettle();
      expect(find.text('Find Medicines Easily'), findsOneWidget);
      for (final title in [
        'Upload Your Prescription',
        'Medicines at Your Doorstep',
      ]) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
      }
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to Orient Plus Pharmacy'), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
      await tester.ensureVisible(find.text('Browse as guest'));
      await tester.tap(find.text('Browse as guest'));
      await tester.pumpAndSettle();
      expect(find.text('Your Health. Our Priority.'), findsOneWidget);
      expect(find.text('Explore demo workspaces'), findsNothing);
      expect(find.text('Customer demo'), findsNothing);
      expect(
        (await SharedPreferences.getInstance()).getBool(onboardingKey),
        true,
      );
      expect(find.byTooltip('Exit workspace'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const UnifiedDemoApp());
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('skip opens welcome with signup and login navigation only', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const UnifiedDemoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Orient Plus Pharmacy'), findsOneWidget);
    await tester.ensureVisible(find.text('Create customer account'));
    await tester.tap(find.text('Create customer account'));
    await tester.pumpAndSettle();
    expect(find.text('Validate registration'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byTooltip('Exit workspace'), findsNothing);
  });

  testWidgets('Urdu onboarding changes direction and controls', (tester) async {
    await tester.pumpWidget(MaterialApp(home: _LanguageFixture()));
    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();
    expect(find.text('صحت کی سہولت آپ کے قریب'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('اگلا'))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0, 768.0, 1024.0, 1440.0, 1920.0]) {
    testWidgets('public landing is responsive at width $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({onboardingKey: true});
      await tester.pumpWidget(const UnifiedDemoApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Browse as guest'));
      await tester.tap(find.text('Browse as guest'));
      await tester.pumpAndSettle();
      expect(find.text('Your Health. Our Priority.'), findsOneWidget);
      expect(find.text('Delivery and payment services'), findsOneWidget);
      expect(
        find.text('All methods below are unavailable for real transactions.'),
        findsOneWidget,
      );
      expect(find.text('Cash on Delivery'), findsOneWidget);
      expect(find.text('Raast'), findsOneWidget);
      expect(find.text('Not configured'), findsNWidgets(3));
      expect(tester.takeException(), isNull);
      final search = find.byType(TextField);
      await tester.ensureVisible(search);
      await tester.enterText(search, 'bandages');
      await tester.pumpAndSettle();
      expect(find.text('Daily Care Bandages'), findsOneWidget);
      expect(find.text('Sample Rx Item'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'connected auth validation and reset use actual gateway contract',
    (tester) async {
      final gateway = TestAuth();
      await tester.pumpWidget(
        MaterialApp(
          home: PremiumAuthPage(gateway: gateway, onBack: () {}),
        ),
      );
      final signIn = find.widgetWithText(FilledButton, 'Sign in');
      await tester.ensureVisible(signIn);
      await tester.tap(signIn);
      await tester.pumpAndSettle();
      expect(gateway.attempts, 0);
      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(find.text('Password required'), findsOneWidget);
      await tester.ensureVisible(find.text('Forgot password?'));
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'tester@example.invalid',
      );
      final reset = find.text('Send reset link');
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(gateway.resets, ['tester@example.invalid']);
      expect(find.textContaining('If the account exists'), findsOneWidget);
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.text('Reset password'), findsNothing);
      expect(find.text('Back to sign in'), findsOneWidget);
    },
  );

  testWidgets(
    'registration preview validates mismatch and never creates account',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PremiumAuthPage(initialView: AuthView.signup, onBack: () {}),
        ),
      );
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Demo Person');
      await tester.enterText(fields.at(1), 'demo@example.invalid');
      await tester.enterText(fields.at(2), 'fictional-password');
      await tester.enterText(fields.at(3), 'different');
      final submit = find.text('Validate registration');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Passwords must match'), findsOneWidget);
      expect(
        find.text('Registration is not enabled. No account was created.'),
        findsNothing,
      );
      await tester.enterText(fields.at(3), 'fictional-password');
      final check = find.byType(CheckboxListTile);
      await tester.ensureVisible(check);
      await tester.tap(check);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(
        find.text('Registration is not enabled. No account was created.'),
        findsOneWidget,
      );
    },
  );
}

class _LanguageFixture extends StatefulWidget {
  @override
  State<_LanguageFixture> createState() => _LanguageFixtureState();
}

class _LanguageFixtureState extends State<_LanguageFixture> {
  bool urdu = false;
  @override
  Widget build(BuildContext context) => CareOnboarding(
    urdu: urdu,
    onLanguage: () => setState(() => urdu = !urdu),
    onComplete: () {},
    onLogin: () {},
  );
}
