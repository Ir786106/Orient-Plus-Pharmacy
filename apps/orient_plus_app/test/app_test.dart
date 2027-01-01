import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orient_plus_app/app.dart';
import 'package:orient_core/workspaces.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('customer enters shared app and cannot open admin routes', (
    tester,
  ) async {
    await tester.pumpWidget(const UnifiedDemoApp());
    await tester.tap(find.text('Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Your pharmacy, closer to home'), findsOneWidget);
    final context = tester.element(find.text('Your pharmacy, closer to home'));
    GoRouter.of(context).go('/pos');
    await tester.pumpAndSettle();
    expect(find.text('Access denied'), findsWidgets);
    await tester.tap(find.byTooltip('Exit workspace'));
    await tester.pumpAndSettle();
    expect(find.text('One pharmacy. Every workspace.'), findsOneWidget);
  });
  for (final role in WorkspaceRole.values) {
    testWidgets('opens ${role.label} workspace', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const UnifiedDemoApp());
      await tester.scrollUntilVisible(find.text(role.label), 260);
      await tester.tap(find.text(role.label));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Exit workspace'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('mobile customer searches, changes cart and cannot checkout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const UnifiedDemoApp());
    await tester.tap(find.text('Customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bandages');
    await tester.pumpAndSettle();
    expect(find.text('Daily Care Bandages'), findsOneWidget);
    expect(find.text('Sample Rx Item'), findsNothing);
    await tester.ensureVisible(find.text('Add to cart'));
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Daily Care Bandages'), findsOneWidget);
    final checkout = find.widgetWithText(FilledButton, 'Checkout unavailable');
    await tester.ensureVisible(checkout);
    expect(tester.widget<FilledButton>(checkout).onPressed, isNull);
    await tester.ensureVisible(find.byTooltip('Remove one unit'));
    await tester.tap(find.byTooltip('Remove one unit'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
