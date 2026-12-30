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
  for (final role in [
    WorkspaceRole.owner,
    WorkspaceRole.cashier,
    WorkspaceRole.inventoryManager,
    WorkspaceRole.pharmacist,
  ]) {
    testWidgets('opens ${role.label} workspace', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const UnifiedDemoApp());
      await tester.ensureVisible(find.text(role.label));
      await tester.tap(find.text(role.label));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Exit workspace'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
