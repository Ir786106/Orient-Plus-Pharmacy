import '../packages/core/lib/backend.dart';
import '../packages/core/lib/connected_read.dart';
import '../packages/core/lib/checkout_draft.dart';

const org = '10000000-0000-4000-8000-000000000001';
const branch = '20000000-0000-4000-8000-000000000001';
const user = '30000000-0000-4000-8000-000000000001';
const id = '40000000-0000-4000-8000-000000000001';
const address = '50000000-0000-4000-8000-000000000001';
const key = '60000000-0000-4000-8000-000000000001';
int passed = 0;
void check(bool condition) {
  if (!condition) throw StateError('Check ${passed + 1} failed');
  passed++;
}

void reject(void Function() action) {
  try {
    action();
  } on ArgumentError {
    passed++;
    return;
  } on StateError {
    passed++;
    return;
  } on UnsupportedError {
    passed++;
    return;
  }
  throw StateError('Expected failure');
}

RetailListing listing({
  String medicine = id,
  String organization = org,
  bool rx = false,
}) => RetailListing.fromRow({
  'id': medicine,
  'organization_id': organization,
  'sku': 'SYNTH',
  'name': 'Synthetic item',
  'price_minor': 15000,
  'requires_prescription': rx,
  'active': true,
  'retail_enabled': true,
});
CheckoutDraft draft() =>
    CheckoutDraft(organizationId: org, branchId: branch, customerId: user);
void main() {
  reject(
    () => CheckoutDraft(
      organizationId: 'invalid',
      branchId: branch,
      customerId: user,
    ),
  );
  final cart = draft();
  check(cart.count == 0 && cart.estimatedSubtotalMinor == 0);
  reject(() => cart.prepare(addressId: address, requestKey: key));
  reject(() => cart.setQuantity(listing(organization: branch), 1));
  reject(() => cart.setQuantity(listing(), -1));
  reject(() => cart.setQuantity(listing(), 101));
  cart.setQuantity(listing(), 2);
  check(cart.count == 1 && cart.estimatedSubtotalMinor == 30000);
  check(!cart.requiresPrescription);
  cart.setQuantity(listing(rx: true), 3);
  check(cart.requiresPrescription && cart.estimatedSubtotalMinor == 45000);
  reject(() => cart.prepare(addressId: 'invalid', requestKey: key));
  reject(() => cart.prepare(addressId: address, requestKey: 'invalid'));
  final request = cart.prepare(addressId: address, requestKey: key);
  check(request.requiresPrescriptionReview);
  check(request.lines.single.quantity == 3);
  final params = request.parametersFor(const AuthIdentity(user));
  check(
    params.length == 5 &&
        params['p_key'] == key &&
        !params.containsKey('total_minor'),
  );
  check(!params.containsKey('customer_id') && !params.containsKey('approved'));
  reject(() => request.parametersFor(const AuthIdentity(branch)));
  reject(() => request.lines.clear());
  reject(() => params['p_key'] = id);
  final items = params['p_items'] as List;
  reject(() => items.clear());
  reject(() => (items.first as Map)['quantity'] = 99);
  cart.setQuantity(listing(), 0);
  check(cart.count == 0 && !cart.requiresPrescription);
  check(request.lines.single.quantity == 3 && request.requestKey == key);
  for (var i = 1; i <= 30; i++) {
    cart.setQuantity(
      listing(
        medicine: '70000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
      ),
      1,
    );
  }
  check(cart.count == 30);
  reject(() => cart.setQuantity(listing(), 1));
  print('PASS: $passed Phase 6B checkout draft checks');
}
