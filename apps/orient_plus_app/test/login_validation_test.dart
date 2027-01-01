import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orient_core/backend.dart';
import 'package:orient_data_access/connected_app.dart';

class _FakeAuth implements AuthGateway {
  int signIns = 0;
  final resets = <String>[];

  @override
  AuthIdentity? get currentIdentity => null;

  @override
  Stream<AuthIdentity?> get changes => const Stream.empty();

  @override
  Future<AuthIdentity?> signIn(String email, String password) async {
    signIns++;
    return null;
  }

  @override
  Future<void> requestPasswordReset(String email) async => resets.add(email);

  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('empty sign in shows validation without backend call', (
    tester,
  ) async {
    final gateway = _FakeAuth();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(gateway: gateway, label: 'Test only'),
      ),
    );
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Password required'), findsOneWidget);
    expect(gateway.signIns, 0);
  });

  testWidgets('reset validates email without requiring a password', (
    tester,
  ) async {
    final gateway = _FakeAuth();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(gateway: gateway, label: 'Test only'),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'bad@');
    await tester.tap(find.text('Request password reset'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(gateway.resets, isEmpty);
    await tester.enterText(
      find.byType(TextFormField).first,
      ' tester@example.invalid ',
    );
    await tester.tap(find.text('Request password reset'));
    await tester.pumpAndSettle();
    expect(gateway.resets, ['tester@example.invalid']);
    expect(find.text('Password required'), findsNothing);
    expect(find.textContaining('If the account exists'), findsOneWidget);
  });
}
