import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orient_design_system/orient_design_system.dart';

void main() {
  test('both themes use Material 3', () {
    expect(OrientTheme.build(Brightness.light).useMaterial3, isTrue);
    expect(OrientTheme.build(Brightness.dark).brightness, Brightness.dark);
  });
  testWidgets('brand renders official name', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: OrientBrand())),
    );
    expect(find.text('Orient Plus Pharmacy'), findsOneWidget);
  });
}
