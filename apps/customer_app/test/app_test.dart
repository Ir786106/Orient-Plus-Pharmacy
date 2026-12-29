import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_customer_app/main.dart';

void main() {
  testWidgets('customer can navigate to demo cart', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CustomerApp()));
    await tester.pumpAndSettle();
    expect(find.text('Your pharmacy, closer to home'), findsOneWidget);
    await tester.tap(find.text('Cart').first);
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty.'), findsOneWidget);
  });
}
