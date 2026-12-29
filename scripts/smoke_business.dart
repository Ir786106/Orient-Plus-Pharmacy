import '../packages/core/lib/business.dart';
import '../packages/core/lib/operations.dart';
import '../packages/core/lib/procurement.dart';

int checks = 0;
void check(bool condition, String label) {
  if (!condition) throw StateError(label);
  checks++;
}

void rejects(void Function() f) {
  try {
    f();
  } catch (_) {
    checks++;
    return;
  }
  throw StateError('Expected rejection');
}

void main() {
  final now = DateTime(2026, 12, 29);
  final customers = DemoCustomerRepository();
  CustomerRecord c(
    String id, {
    String name = 'Fictional',
    String email = 'demo@example.test',
    String phone = '03000000000',
  }) => CustomerRecord(
    id: id,
    name: name,
    email: email,
    phone: phone,
    address: 'Synthetic',
    segment: CustomerSegment.loyalty,
  );
  rejects(() => customers.save(c('x', name: '')));
  rejects(() => customers.save(c('x', email: 'bad')));
  rejects(() => customers.save(c('x', phone: 'a')));
  rejects(() => customers.save(c('Walk-in demo')));
  customers.save(c('C1'));
  check(customers.customers.length == 3, 'add');
  rejects(() => customers.save(c('C2')));
  customers.save(c('C1', name: 'Renamed'));
  check(customers.customers.last.name == 'Renamed', 'edit stable id');
  rejects(
    () =>
        customers.recordFeedback(CustomerFeedback('F', 'unknown', 4, '', now)),
  );
  rejects(
    () => customers.recordFeedback(CustomerFeedback('F', 'C1', 6, '', now)),
  );
  customers.recordFeedback(CustomerFeedback('F', 'C1', 4, 'Demo', now));
  rejects(
    () => customers.recordFeedback(CustomerFeedback('F', 'C1', 4, 'Demo', now)),
  );
  check(customers.feedback.length == 1, 'feedback');
  final stock = DemoOperationsRepository(today: now);
  final procurement = DemoProcurementRepository(stock);
  final s = SaleReceipt(
    id: 'S1',
    at: now,
    customerLabel: 'C1',
    lines: const [SaleLine('P001', 'demo', 2, 12000)],
    allocations: [],
    discountMinor: 1000,
    taxMinor: 500,
    payment: DemoPayment.cash,
  );
  final other = SaleReceipt(
    id: 'S2',
    at: now.subtract(const Duration(days: 1)),
    customerLabel: 'Other',
    lines: const [SaleLine('P001', 'demo', 1, 10000)],
    allocations: [],
    discountMinor: 0,
    taxMinor: 0,
    payment: DemoPayment.cash,
  );
  final ops = OperationsSnapshot(
    medicines: stock.snapshot.medicines,
    batches: [],
    movements: [],
    sales: [s, other],
    refunds: [
      RefundRecord('S1', 23500, 'Demo', now.add(const Duration(hours: 1))),
    ],
  );
  final a = CustomerActivity(ops, 'C1');
  check(a.sales.length == 1 && a.refunds.length == 1, 'scoped history');
  check(a.netMinor == 0 && a.points == 0, 'refund reverses loyalty');
  check(CustomerActivity(ops, 'Other').points == 1, 'loyalty');
  procurement.createOrder(
    PurchaseOrder(
      id: 'P',
      supplierId: 'SUP-001',
      createdAt: now,
      lines: const [PurchaseLine('P001', 2, 10000)],
      discountBps: 0,
      taxBps: 0,
    ),
  );
  procurement.approve('P');
  procurement.receive(
    requestId: 'R',
    orderId: 'P',
    medicineId: 'P001',
    lot: 'FIN-LOT',
    expiry: now.add(const Duration(days: 90)),
    quantity: 2,
    invoiceRef: 'INV-FIN',
    at: now,
  );
  procurement.recordPayment(
    SupplierPayment('PAY', 'SUP-001', 5000, 'PAY-REF', now),
  );
  final report = LedgerReport(
    operations: ops,
    procurement: procurement.snapshot,
    start: now,
    end: now.add(const Duration(days: 1)),
  );
  check(report.salesCount == 1 && report.saleMinor == 23500, 'period sales');
  check(report.refundMinor == 23500 && report.netSalesMinor == 0, 'returns');
  check(
    report.purchaseMinor == 20000 && report.netPurchasesMinor == 20000,
    'purchases',
  );
  check(
    report.paymentMinor == 5000 && report.currentPayableMinor == 15000,
    'payable',
  );
  check(report.grossUnitsByProduct['P001'] == 2, 'product units');
  check(
    report.costOfGoodsMinor == null && report.netProfitMinor == null,
    'no fabricated cost',
  );
  check(report.csv().contains('net_profit,unavailable'), 'export');
  rejects(
    () => LedgerReport(
      operations: ops,
      procurement: procurement.snapshot,
      start: now,
      end: now,
    ),
  );
  check(
    reportStart(ReportPeriod.weekly, now).weekday == DateTime.monday,
    'week',
  );
  check(reportStart(ReportPeriod.monthly, now) == DateTime(2026, 12), 'month');
  check(reportStart(ReportPeriod.yearly, now) == DateTime(2026), 'year');
  print('Business smoke checks: $checks passed');
}
