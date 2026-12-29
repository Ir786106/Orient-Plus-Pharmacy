import '../packages/core/lib/operations.dart';

int checks = 0;
void check(bool result, String label) {
  if (!result) throw StateError(label);
  checks++;
}

void rejects(void Function() task, String label) {
  try {
    task();
  } catch (_) {
    checks++;
    return;
  }
  throw StateError('Expected failure: $label');
}

void main() {
  final now = DateTime(2026, 12, 29);
  final repository = DemoOperationsRepository(today: now);
  check(
    repository.snapshot.available('P001', now) == 48,
    'expired lot excluded',
  );
  check(
    repository.snapshot.available('P002', now) == 64,
    'quarantined lot excluded',
  );
  repository.receiveBatch(
    InventoryBatch(
      id: 'earlier',
      medicineId: 'P001',
      lot: 'EARLY',
      expiry: now.add(const Duration(days: 10)),
      quantity: 3,
      warehouse: 'Main branch',
    ),
    now,
  );
  check(repository.snapshot.available('P001', now) == 51, 'receiving');
  SaleReceipt sale(
    String key,
    Map<String, int> items, {
    int discount = 0,
    int tax = 0,
  }) => repository.checkout(
    requestId: key,
    quantities: items,
    customerLabel: 'Walk-in demo',
    discountBps: discount,
    taxBps: tax,
    payment: DemoPayment.cash,
    at: now,
  );
  final receipt = sale('s1', {'P001': 5}, discount: 1000, tax: 500);
  check(
    repository.snapshot.batches.firstWhere((b) => b.id == 'earlier').quantity ==
        0,
    'FEFO first',
  );
  check(
    repository.snapshot.batches.firstWhere((b) => b.id == 'B-P001').quantity ==
        46,
    'FEFO remainder',
  );
  check(
    receipt.subtotalMinor == 120000 &&
        receipt.discountMinor == 12000 &&
        receipt.taxMinor == 5400 &&
        receipt.totalMinor == 113400,
    'PKR math',
  );
  final before = repository.snapshot.available('P001', now);
  check(
    identical(sale('s1', {'P001': 5}, discount: 1000, tax: 500), receipt),
    'idempotency',
  );
  check(
    repository.snapshot.available('P001', now) == before,
    'no duplicate inventory move',
  );
  rejects(() => sale('s1', {'P001': 1}), 'idempotency mismatch');
  rejects(() => sale('rx', {'P005': 1}), 'Rx gate');
  rejects(() => sale('too-many', {'P001': 100}), 'oversell');
  rejects(() => sale('atomic', {'P001': 1, 'P006': 1}), 'mixed shortage');
  check(repository.snapshot.available('P001', now) == before, 'atomic failure');
  rejects(
    () => repository.adjustStock('B-P001', -100, 'count', now),
    'negative stock',
  );
  rejects(
    () => repository.adjustStock('B-EXPIRED', 1, 'restock', now),
    'expired stock',
  );
  rejects(() => repository.adjustStock('B-P001', 1, '', now), 'missing reason');
  repository.adjustStock('B-P001', -1, 'Demo count adjustment', now);
  check(repository.snapshot.available('P001', now) == before - 1, 'adjustment');
  rejects(() => calculateDemoQuote(100, -1, 0), 'invalid percent');
  final m = repository.snapshot.medicines.first;
  rejects(
    () => repository.saveMedicine(
      MedicineRecord(
        id: 'NEW',
        name: 'New item',
        category: m.category,
        brand: m.brand,
        generic: m.generic,
        manufacturer: m.manufacturer,
        barcode: m.barcode,
        priceMinor: 100,
        reorderLevel: 5,
        requiresPrescription: false,
      ),
    ),
    'duplicate barcode',
  );
  check(repository.snapshot.sales.length == 1, 'one receipt');
  final rx = repository.snapshot.medicine('P005');
  rejects(
    () => repository.saveMedicine(
      MedicineRecord(
        id: rx.id,
        name: rx.name,
        category: rx.category,
        brand: rx.brand,
        generic: rx.generic,
        manufacturer: rx.manufacturer,
        barcode: rx.barcode,
        priceMinor: rx.priceMinor,
        reorderLevel: rx.reorderLevel,
        requiresPrescription: false,
      ),
    ),
    'Rx downgrade blocked',
  );
  final availableBeforeReturn = repository.snapshot.available('P001', now);
  final refund = repository.refundSale('s1', 'Synthetic customer return', now);
  check(refund.amountMinor == receipt.totalMinor, 'full refund amount');
  check(repository.snapshot.revenueMinor == 0, 'net revenue excludes refund');
  check(
    repository.snapshot.available('P001', now) == availableBeforeReturn,
    'refund never auto restocks',
  );
  check(
    repository.snapshot.batches
            .where(
              (b) =>
                  b.id.startsWith('RETURN-') &&
                  b.condition == BatchCondition.quarantine,
            )
            .fold<int>(0, (n, b) => n + b.quantity) ==
        5,
    'return quarantine quantities',
  );
  rejects(
    () => repository.refundSale('s1', 'duplicate', now),
    'duplicate refund',
  );
  repository.blockBatch('B-P002', BatchCondition.recalled, 'Demo recall', now);
  check(
    repository.snapshot.available('P002', now) == 0,
    'recall excludes stock',
  );
  rejects(
    () =>
        repository.blockBatch('B-P002', BatchCondition.saleable, 'unsafe', now),
    'no unblock in demo',
  );
  print('PASS: $checks operations smoke checks');
}
