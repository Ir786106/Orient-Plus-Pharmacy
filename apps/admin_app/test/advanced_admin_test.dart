import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orient_admin_app/main.dart';

void main() {
  testWidgets('desktop navigation reaches procurement, CRM and finance', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: AdminApp()));
    await tester.pumpAndSettle();
    for (final entry in const {
      'Suppliers': 'Supplier management',
      'Purchases': 'Purchase orders',
      'Customers': 'Synthetic CRM | POS receipt history',
      'Finance': 'Financial reports',
    }.entries) {
      final nav = find.text(entry.key).first;
      await tester.ensureVisible(nav);
      await tester.tap(nav);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('mobile more navigation reaches suppliers', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: AdminApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Suppliers'));
    await tester.tap(find.text('Suppliers'));
    await tester.pumpAndSettle();
    expect(find.text('Supplier management'), findsOneWidget);
  });
}
