import '../packages/core/lib/operations.dart';
import '../packages/core/lib/procurement.dart';

int checks = 0;
void check(bool result, String label) {
  if (!result) throw StateError(label);
  checks++;
}

void rejects(void Function() call, String label) {
  try {
    call();
  } catch (_) {
    checks++;
    return;
  }
  throw StateError('Expected rejection: $label');
}

void main() {
  final now = DateTime(2026, 12, 29);
  final stock = DemoOperationsRepository(today: now);
  final repo = DemoProcurementRepository(stock);
  final expiry = now.add(const Duration(days: 90));
  Supplier supplier(
    String id,
    String company, {
    String email = 'test@demo.example',
  }) => Supplier(
    id: id,
    company: company,
    contact: 'Demo',
    email: email,
    phone: 'Demo',
    address: 'Demo',
    category: 'Supplies',
  );
  rejects(
    () => repo.saveSupplier(supplier('x', 'Invalid', email: 'bad')),
    'email',
  );
  rejects(
    () =>
        repo.saveSupplier(supplier('x', repo.snapshot.suppliers.first.company)),
    'duplicate supplier',
  );
  repo.saveSupplier(supplier('SUP-3', 'Demo Three'));
  check(repo.snapshot.search('three').single.id == 'SUP-3', 'supplier search');
  PurchaseOrder po(
    String id, {
    List<PurchaseLine> lines = const [PurchaseLine('P001', 10, 10000)],
    int discount = 1000,
    int tax = 500,
  }) => PurchaseOrder(
    id: id,
    supplierId: 'SUP-3',
    createdAt: now,
    lines: lines,
    discountBps: discount,
    taxBps: tax,
  );
  rejects(
    () => repo.createOrder(
      po('bad', lines: const [PurchaseLine('P001', 0, 100)]),
    ),
    'invalid quantity',
  );
  rejects(
    () => repo.createOrder(
      po(
        'bad',
        lines: const [
          PurchaseLine('P001', 1, 100),
          PurchaseLine('P001', 1, 100),
        ],
      ),
    ),
    'duplicate line',
  );
  rejects(() => repo.createOrder(po('bad', discount: 10001)), 'bad discount');
  repo.createOrder(po('PO-1'));
  check(repo.snapshot.order('PO-1').quote.totalMinor == 94500, 'quote');
  PurchaseReceipt receive(
    String id,
    int qty, {
    String lot = 'LOT-A',
    String invoice = 'INV-A',
    DateTime? exp,
  }) => repo.receive(
    requestId: id,
    orderId: 'PO-1',
    medicineId: 'P001',
    lot: lot,
    expiry: exp ?? expiry,
    quantity: qty,
    invoiceRef: invoice,
    at: now,
  );
  rejects(() => receive('r1', 4), 'draft receipt');
  repo.approve('PO-1');
  check(
    repo.snapshot.order('PO-1').status == PurchaseStatus.approved,
    'approval',
  );
  rejects(() => repo.approve('PO-1'), 'repeat approval');
  rejects(() => receive('expired', 1, exp: now), 'expiry');
  check(
    stock.snapshot.available('P001', now) == 48 &&
        repo.snapshot.receipts.isEmpty,
    'failed receipt atomic',
  );
  final r1 = receive('r1', 4);
  check(r1.amountMinor == 37800, 'partial invoice');
  check(stock.snapshot.available('P001', now) == 52, 'inventory linkage');
  check(
    repo.snapshot.order('PO-1').status == PurchaseStatus.partiallyReceived,
    'partial',
  );
  check(identical(receive('r1', 4), r1), 'idempotent replay');
  rejects(() => receive('r1', 3), 'receipt conflict');
  rejects(() => receive('r2', 1, lot: 'LOT-B'), 'duplicate invoice');
  rejects(
    () => receive('r2', 7, lot: 'LOT-B', invoice: 'INV-B'),
    'overreceive',
  );
  rejects(() => receive('r2', 1, invoice: 'INV-B'), 'duplicate lot');
  rejects(() => repo.cancel('PO-1'), 'cannot cancel received order');
  check(stock.snapshot.available('P001', now) == 52, 'no duplicate stock');
  final r2 = receive('r2', 6, lot: 'LOT-B', invoice: 'INV-B');
  check(r2.amountMinor == 56700, 'remaining invoice');
  check(
    repo.snapshot.order('PO-1').status == PurchaseStatus.received &&
        repo.snapshot.payable('SUP-3') == 94500,
    'received and payable',
  );
  final returned = repo.returnToSupplier(
    requestId: 'RET-1',
    receiptId: 'r1',
    quantity: 2,
    reason: 'Demo return',
    at: now,
  );
  check(returned.creditMinor == 18900, 'return credit');
  check(stock.snapshot.available('P001', now) == 56, 'return stock decrement');
  check(repo.snapshot.payable('SUP-3') == 75600, 'return payable');
  check(
    identical(
      repo.returnToSupplier(
        requestId: 'RET-1',
        receiptId: 'r1',
        quantity: 2,
        reason: 'Demo return',
        at: now,
      ),
      returned,
    ),
    'duplicate return idempotent',
  );
  rejects(
    () => repo.returnToSupplier(
      requestId: 'RET-2',
      receiptId: 'r1',
      quantity: 3,
      reason: 'Demo',
      at: now,
    ),
    'overreturn',
  );
  repo.recordPayment(SupplierPayment('PAY-1', 'SUP-3', 10000, 'DEMO-REF', now));
  check(repo.snapshot.payable('SUP-3') == 65600, 'payment');
  rejects(
    () => repo.recordPayment(
      SupplierPayment('PAY-1', 'SUP-3', 10000, 'DEMO-REF', now),
    ),
    'duplicate payment',
  );
  rejects(
    () => repo.recordPayment(
      SupplierPayment('PAY-2', 'SUP-3', 70000, 'DEMO-REF2', now),
    ),
    'overpay',
  );
  repo.createOrder(po('PO-2'));
  repo.cancel('PO-2');
  check(
    repo.snapshot.order('PO-2').status == PurchaseStatus.cancelled,
    'cancel draft',
  );
  rejects(() => repo.approve('PO-2'), 'cancelled approval');
  print('PASS: $checks procurement smoke checks');
}
