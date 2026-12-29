import 'operations.dart';
import 'procurement.dart';

enum CustomerSegment { regular, loyalty, inactive }

class CustomerRecord {
  const CustomerRecord({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.segment,
  });
  final String id, name, email, phone, address;
  final CustomerSegment segment;
}

class CustomerFeedback {
  const CustomerFeedback(
    this.id,
    this.customerId,
    this.rating,
    this.note,
    this.at,
  );
  final String id, customerId, note;
  final int rating;
  final DateTime at;
}

abstract interface class CustomerRepository {
  List<CustomerRecord> get customers;
  List<CustomerFeedback> get feedback;
  void save(CustomerRecord customer);
  void recordFeedback(CustomerFeedback feedback);
}

class DemoCustomerRepository implements CustomerRepository {
  final Map<String, CustomerRecord> _records = {
    for (final name in ['Demo customer A', 'Demo customer B'])
      name: CustomerRecord(
        id: name,
        name: name,
        email: '',
        phone: '',
        address: 'Synthetic address',
        segment: CustomerSegment.regular,
      ),
  };
  final Map<String, CustomerFeedback> _feedback = {};
  @override
  List<CustomerRecord> get customers => List.unmodifiable(_records.values);
  @override
  List<CustomerFeedback> get feedback => List.unmodifiable(_feedback.values);
  @override
  void save(CustomerRecord c) {
    if (c.id.trim().isEmpty ||
        c.id == 'Walk-in demo' ||
        c.name.trim().isEmpty ||
        c.name.length > 100 ||
        c.address.length > 300 ||
        (c.email.isNotEmpty &&
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(c.email)) ||
        (c.phone.isNotEmpty &&
            !RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(c.phone))) {
      throw ArgumentError('Invalid synthetic customer details');
    }
    if (c.email.isNotEmpty &&
        _records.values.any(
          (other) =>
              other.id != c.id &&
              other.email.toLowerCase() == c.email.toLowerCase(),
        )) {
      throw StateError('Email already belongs to a customer');
    }
    _records[c.id] = c;
  }

  @override
  void recordFeedback(CustomerFeedback f) {
    if (!_records.containsKey(f.customerId) ||
        f.id.trim().isEmpty ||
        _feedback.containsKey(f.id) ||
        f.rating < 1 ||
        f.rating > 5 ||
        f.note.length > 500) {
      throw ArgumentError('Invalid or duplicate feedback');
    }
    _feedback[f.id] = f;
  }
}

class CustomerActivity {
  CustomerActivity(OperationsSnapshot operations, String customerId)
    : sales = List.unmodifiable(
        operations.sales.where((s) => s.customerLabel == customerId),
      ),
      refunds = List.unmodifiable(
        operations.refunds.where(
          (r) => operations.sales.any(
            (s) => s.id == r.saleId && s.customerLabel == customerId,
          ),
        ),
      );
  final List<SaleReceipt> sales;
  final List<RefundRecord> refunds;
  int get netMinor =>
      sales.fold(0, (n, s) => n + s.totalMinor) -
      refunds.fold(0, (n, r) => n + r.amountMinor);
  // Illustrative: one point per PKR 100 in net receipts; no redemption.
  int get points => netMinor ~/ 10000;
}

enum ReportPeriod { daily, weekly, monthly, yearly }

class LedgerReport {
  LedgerReport({
    required OperationsSnapshot operations,
    required ProcurementSnapshot procurement,
    required DateTime start,
    required DateTime end,
  }) {
    if (!start.isBefore(end)) throw ArgumentError('Invalid report date range');
    bool within(DateTime at) => !at.isBefore(start) && at.isBefore(end);
    final sales = operations.sales.where((s) => within(s.at)).toList();
    saleMinor = sales.fold(0, (n, s) => n + s.totalMinor);
    salesCount = sales.length;
    refundMinor = operations.refunds
        .where((r) => within(r.at))
        .fold(0, (n, r) => n + r.amountMinor);
    purchaseMinor = procurement.receipts
        .where((r) => within(r.at))
        .fold(0, (n, r) => n + r.amountMinor);
    purchaseReturnMinor = procurement.returns
        .where((r) => within(r.at))
        .fold(0, (n, r) => n + r.creditMinor);
    paymentMinor = procurement.payments
        .where((p) => within(p.at))
        .fold(0, (n, p) => n + p.amountMinor);
    currentPayableMinor = procurement.totalPayable;
    final units = <String, int>{};
    for (final sale in sales) {
      for (final line in sale.lines) {
        units.update(
          line.medicineId,
          (q) => q + line.quantity,
          ifAbsent: () => line.quantity,
        );
      }
    }
    grossUnitsByProduct = Map.unmodifiable(units);
  }
  late final int saleMinor,
      salesCount,
      refundMinor,
      purchaseMinor,
      purchaseReturnMinor,
      paymentMinor,
      currentPayableMinor;
  late final Map<String, int> grossUnitsByProduct;
  int get netSalesMinor => saleMinor - refundMinor;
  int get netPurchasesMinor => purchaseMinor - purchaseReturnMinor;
  // Opening batch costs, tax accounting and verified expenses are unavailable.
  int? get costOfGoodsMinor => null;
  int? get netProfitMinor => null;
  String csv() => [
    'metric,amount_minor_pkr',
    'gross_sales,$saleMinor',
    'sales_returns,$refundMinor',
    'net_sales,$netSalesMinor',
    'purchases,$purchaseMinor',
    'purchase_returns,$purchaseReturnMinor',
    'net_purchases,$netPurchasesMinor',
    'supplier_payments,$paymentMinor',
    'current_accounts_payable,$currentPayableMinor',
    'cost_of_goods,unavailable',
    'net_profit,unavailable',
  ].join('\n');
}

DateTime reportStart(ReportPeriod period, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return switch (period) {
    ReportPeriod.daily => today,
    ReportPeriod.weekly => today.subtract(Duration(days: today.weekday - 1)),
    ReportPeriod.monthly => DateTime(now.year, now.month),
    ReportPeriod.yearly => DateTime(now.year),
  };
}
