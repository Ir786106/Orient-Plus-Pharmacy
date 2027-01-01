import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_admin_app/main.dart';

void main() {
  testWidgets('admin starts at dashboard and navigates to inventory', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: AdminApp()));
    await tester.pumpAndSettle();
    expect(find.text('Pharmacy overview'), findsOneWidget);
    await tester.tap(find.text('Inventory').first);
    await tester.pumpAndSettle();
    expect(find.text('Stock summary | mock repository'), findsOneWidget);
  });

  testWidgets('desktop POS records synthetic receipt', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: AdminApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('POS').first);
    await tester.pumpAndSettle();
    expect(find.text('Point of sale'), findsOneWidget);
    final add = find.byTooltip('Add Daily Care Bandages');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    final complete = find.text('Complete demo sale');
    await Scrollable.ensureVisible(tester.element(complete), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(complete.hitTestable(), findsOneWidget);
    await tester.tap(complete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record demo sale'));
    await tester.pumpAndSettle();
    expect(find.text('Demo receipt - not a fiscal invoice'), findsOneWidget);
  });

  testWidgets(
    'mobile more menu hides restricted review and provides transfers',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const ProviderScope(child: AdminApp()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('Review'), findsNothing);
      await tester.ensureVisible(find.text('Transfers'));
      await tester.tap(find.text('Transfers'));
      await tester.pumpAndSettle();
      expect(
        find.text('Workforce and administration | synthetic local data'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
