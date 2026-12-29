import 'operations.dart';

enum SupplierStatus { active, inactive }

enum PurchaseStatus { draft, approved, partiallyReceived, received, cancelled }

class Supplier {
  const Supplier({
    required this.id,
    required this.company,
    required this.contact,
    required this.email,
    required this.phone,
    required this.address,
    required this.category,
    this.status = SupplierStatus.active,
  });
  final String id, company, contact, email, phone, address, category;
  final SupplierStatus status;
}

class PurchaseLine {
  const PurchaseLine(this.medicineId, this.quantity, this.unitCostMinor);
  final String medicineId;
  final int quantity, unitCostMinor;
  int get subtotalMinor => quantity * unitCostMinor;
}

class PurchaseOrder {
  PurchaseOrder({
    required this.id,
    required this.supplierId,
    required this.createdAt,
    required List<PurchaseLine> lines,
    required this.discountBps,
    required this.taxBps,
    this.status = PurchaseStatus.draft,
  }) : lines = List.unmodifiable(lines);
  final String id, supplierId;
  final DateTime createdAt;
  final List<PurchaseLine> lines;
  final int discountBps, taxBps;
  final PurchaseStatus status;
  int get subtotalMinor =>
      lines.fold(0, (sum, line) => sum + line.subtotalMinor);
  SaleQuote get quote => calculateDemoQuote(subtotalMinor, discountBps, taxBps);
  PurchaseOrder withStatus(PurchaseStatus value) => PurchaseOrder(
    id: id,
    supplierId: supplierId,
    createdAt: createdAt,
    lines: lines,
    discountBps: discountBps,
    taxBps: taxBps,
    status: value,
  );
}

class PurchaseReceipt {
  const PurchaseReceipt({
    required this.id,
    required this.orderId,
    required this.medicineId,
    required this.batchId,
    required this.lot,
    required this.expiry,
    required this.quantity,
    required this.invoiceRef,
    required this.amountMinor,
    required this.at,
  });
  final String id, orderId, medicineId, batchId, lot, invoiceRef;
  final DateTime expiry, at;
  final int quantity, amountMinor;
}

class PurchaseReturn {
  const PurchaseReturn(
    this.id,
    this.receiptId,
    this.quantity,
    this.creditMinor,
    this.reason,
    this.at,
  );
  final String id, receiptId, reason;
  final int quantity, creditMinor;
  final DateTime at;
}

class SupplierPayment {
  const SupplierPayment(
    this.id,
    this.supplierId,
    this.amountMinor,
    this.reference,
    this.at,
  );
  final String id, supplierId, reference;
  final int amountMinor;
  final DateTime at;
}

class ProcurementSnapshot {
  ProcurementSnapshot({
    required List<Supplier> suppliers,
    required List<PurchaseOrder> orders,
    required List<PurchaseReceipt> receipts,
    required List<PurchaseReturn> returns,
    required List<SupplierPayment> payments,
  }) : suppliers = List.unmodifiable(suppliers),
       orders = List.unmodifiable(orders),
       receipts = List.unmodifiable(receipts),
       returns = List.unmodifiable(returns),
       payments = List.unmodifiable(payments);
  final List<Supplier> suppliers;
  final List<PurchaseOrder> orders;
  final List<PurchaseReceipt> receipts;
  final List<PurchaseReturn> returns;
  final List<SupplierPayment> payments;
  Supplier supplier(String id) => suppliers.firstWhere((s) => s.id == id);
  PurchaseOrder order(String id) => orders.firstWhere((o) => o.id == id);
  PurchaseReceipt receipt(String id) => receipts.firstWhere((r) => r.id == id);
  int received(String orderId, String medicineId) => receipts
      .where((r) => r.orderId == orderId && r.medicineId == medicineId)
      .fold(0, (n, r) => n + r.quantity);
  int returned(String receiptId) => returns
      .where((r) => r.receiptId == receiptId)
      .fold(0, (n, r) => n + r.quantity);
  int invoiced(String supplierId) => receipts
      .where((r) => order(r.orderId).supplierId == supplierId)
      .fold(0, (n, r) => n + r.amountMinor);
  int credited(String supplierId) => returns
      .where(
        (r) => order(receipt(r.receiptId).orderId).supplierId == supplierId,
      )
      .fold(0, (n, r) => n + r.creditMinor);
  int paid(String supplierId) => payments
      .where((p) => p.supplierId == supplierId)
      .fold(0, (n, p) => n + p.amountMinor);
  int payable(String supplierId) =>
      invoiced(supplierId) - credited(supplierId) - paid(supplierId);
  int get totalPayable => suppliers.fold(0, (n, s) => n + payable(s.id));
  int get purchaseMinor =>
      receipts.fold(0, (n, r) => n + r.amountMinor) -
      returns.fold(0, (n, r) => n + r.creditMinor);
  List<Supplier> search(String query) => suppliers
      .where(
        (s) => '${s.company} ${s.contact} ${s.category} ${s.email}'
            .toLowerCase()
            .contains(query.trim().toLowerCase()),
      )
      .toList();
}

abstract interface class ProcurementRepository {
  ProcurementSnapshot get snapshot;
  void saveSupplier(Supplier supplier);
  void createOrder(PurchaseOrder order);
  void approve(String orderId);
  void cancel(String orderId);
  PurchaseReceipt receive({
    required String requestId,
    required String orderId,
    required String medicineId,
    required String lot,
    required DateTime expiry,
    required int quantity,
    required String invoiceRef,
    required DateTime at,
  });
  PurchaseReturn returnToSupplier({
    required String requestId,
    required String receiptId,
    required int quantity,
    required String reason,
    required DateTime at,
  });
  void recordPayment(SupplierPayment payment);
}

/// Synchronous, single-branch synthetic repository. A production adapter must
/// commit procurement, accounts payable and inventory in one SQL transaction.
class DemoProcurementRepository implements ProcurementRepository {
  DemoProcurementRepository(this.inventory);
  final OperationsRepository inventory;
  ProcurementSnapshot _state = ProcurementSnapshot(
    suppliers: const [
      Supplier(
        id: 'SUP-001',
        company: 'Crescent Demo Distribution',
        contact: 'Demo contact A',
        email: 'orders@crescent.example',
        phone: 'Demo phone A',
        address: 'Demo warehouse A',
        category: 'Healthcare supplies',
      ),
      Supplier(
        id: 'SUP-002',
        company: 'Greenline Demo Wholesale',
        contact: 'Demo contact B',
        email: 'orders@greenline.example',
        phone: 'Demo phone B',
        address: 'Demo warehouse B',
        category: 'Personal care',
      ),
    ],
    orders: [],
    receipts: [],
    returns: [],
    payments: [],
  );
  final Map<String, String> _receiptKeys = {}, _returnKeys = {};
  @override
  ProcurementSnapshot get snapshot => _state;
  void _replace({
    List<Supplier>? suppliers,
    List<PurchaseOrder>? orders,
    List<PurchaseReceipt>? receipts,
    List<PurchaseReturn>? returns,
    List<SupplierPayment>? payments,
  }) {
    _state = ProcurementSnapshot(
      suppliers: suppliers ?? _state.suppliers,
      orders: orders ?? _state.orders,
      receipts: receipts ?? _state.receipts,
      returns: returns ?? _state.returns,
      payments: payments ?? _state.payments,
    );
  }

  @override
  void saveSupplier(Supplier supplier) {
    if ([
          supplier.id,
          supplier.company,
          supplier.contact,
          supplier.email,
          supplier.phone,
          supplier.address,
          supplier.category,
        ].any((s) => s.trim().isEmpty) ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(supplier.email.trim()))
      throw ArgumentError(
        'Complete company, contact, category, address and valid email.',
      );
    if (_state.suppliers.any(
      (s) =>
          s.id != supplier.id &&
          s.company.trim().toLowerCase() ==
              supplier.company.trim().toLowerCase(),
    ))
      throw StateError('Supplier company already exists.');
    final next = [..._state.suppliers];
    final i = next.indexWhere((s) => s.id == supplier.id);
    if (i < 0) {
      next.add(supplier);
    } else {
      next[i] = supplier;
    }
    _replace(suppliers: next);
  }

  @override
  void createOrder(PurchaseOrder order) {
    if (order.id.trim().isEmpty ||
        order.lines.isEmpty ||
        order.status != PurchaseStatus.draft ||
        _state.orders.any((o) => o.id == order.id))
      throw ArgumentError('New unique draft order with lines required.');
    if (_state.supplier(order.supplierId).status != SupplierStatus.active)
      throw StateError('Supplier is inactive.');
    final seen = <String>{};
    for (final line in order.lines) {
      inventory.snapshot.medicine(line.medicineId);
      if (line.quantity <= 0 ||
          line.quantity > 100000 ||
          line.unitCostMinor <= 0 ||
          line.unitCostMinor > 1000000000 ||
          !seen.add(line.medicineId))
        throw ArgumentError(
          'Unique medicines, positive bounded quantities and costs required.',
        );
    }
    order.quote;
    _replace(orders: [..._state.orders, order]);
  }

  void _status(String id, PurchaseStatus status) => _replace(
    orders: [
      for (final o in _state.orders) o.id == id ? o.withStatus(status) : o,
    ],
  );
  @override
  void approve(String orderId) {
    final order = _state.order(orderId);
    if (order.status != PurchaseStatus.draft ||
        _state.supplier(order.supplierId).status != SupplierStatus.active)
      throw StateError('Only a draft for an active supplier can be approved.');
    _status(orderId, PurchaseStatus.approved);
  }

  @override
  void cancel(String orderId) {
    final order = _state.order(orderId);
    if (order.status != PurchaseStatus.draft &&
        order.status != PurchaseStatus.approved)
      throw StateError('Orders with receipts cannot be cancelled.');
    _status(orderId, PurchaseStatus.cancelled);
  }

  @override
  PurchaseReceipt receive({
    required String requestId,
    required String orderId,
    required String medicineId,
    required String lot,
    required DateTime expiry,
    required int quantity,
    required String invoiceRef,
    required DateTime at,
  }) {
    final fingerprint = Uri(
      queryParameters: {
        'order': orderId,
        'medicine': medicineId,
        'lot': lot.trim(),
        'expiry': expiry.toIso8601String(),
        'quantity': '$quantity',
        'invoice': invoiceRef.trim(),
      },
    ).query;
    if (_receiptKeys.containsKey(requestId)) {
      if (_receiptKeys[requestId] != fingerprint)
        throw StateError('Receipt key reused with different details.');
      return _state.receipt(requestId);
    }
    final order = _state.order(orderId);
    if (requestId.trim().isEmpty ||
        lot.trim().isEmpty ||
        invoiceRef.trim().isEmpty ||
        quantity <= 0)
      throw ArgumentError(
        'Receipt ID, lot, invoice and positive quantity required.',
      );
    if (order.status != PurchaseStatus.approved &&
        order.status != PurchaseStatus.partiallyReceived)
      throw StateError('Order is not approved for receiving.');
    if (_state.receipts.any(
      (r) =>
          _state.order(r.orderId).supplierId == order.supplierId &&
          r.invoiceRef.toLowerCase() == invoiceRef.trim().toLowerCase(),
    ))
      throw StateError('Supplier invoice reference already recorded.');
    final line = order.lines.firstWhere((l) => l.medicineId == medicineId);
    if (quantity + _state.received(orderId, medicineId) > line.quantity)
      throw StateError('Quantity exceeds outstanding order.');
    final priorSubtotal = order.lines.fold<int>(
      0,
      (n, l) => n + _state.received(orderId, l.medicineId) * l.unitCostMinor,
    );
    final before = calculateDemoQuote(
      priorSubtotal,
      order.discountBps,
      order.taxBps,
    ).totalMinor;
    final after = calculateDemoQuote(
      priorSubtotal + quantity * line.unitCostMinor,
      order.discountBps,
      order.taxBps,
    ).totalMinor;
    final batch = InventoryBatch(
      id: 'PO-LOT-$requestId',
      medicineId: medicineId,
      lot: lot.trim(),
      expiry: expiry,
      quantity: quantity,
      warehouse: 'Main branch',
      unitCostMinor: line.unitCostMinor,
    );
    final receipt = PurchaseReceipt(
      id: requestId,
      orderId: orderId,
      medicineId: medicineId,
      batchId: batch.id,
      lot: batch.lot,
      expiry: expiry,
      quantity: quantity,
      invoiceRef: invoiceRef.trim(),
      amountMinor: after - before,
      at: at,
    );
    final complete = order.lines.every(
      (l) =>
          _state.received(orderId, l.medicineId) +
              (l.medicineId == medicineId ? quantity : 0) ==
          l.quantity,
    );
    final next = ProcurementSnapshot(
      suppliers: _state.suppliers,
      orders: [
        for (final o in _state.orders)
          o.id == orderId
              ? o.withStatus(
                  complete
                      ? PurchaseStatus.received
                      : PurchaseStatus.partiallyReceived,
                )
              : o,
      ],
      receipts: [..._state.receipts, receipt],
      returns: _state.returns,
      payments: _state.payments,
    );
    inventory.receiveBatch(
      batch,
      at,
    ); // The existing ledger rejects expired/duplicate lots.
    _state = next;
    _receiptKeys[requestId] = fingerprint;
    return receipt;
  }

  @override
  PurchaseReturn returnToSupplier({
    required String requestId,
    required String receiptId,
    required int quantity,
    required String reason,
    required DateTime at,
  }) {
    final fingerprint = Uri(
      queryParameters: {
        'receipt': receiptId,
        'qty': '$quantity',
        'reason': reason.trim(),
      },
    ).query;
    if (_returnKeys.containsKey(requestId)) {
      if (_returnKeys[requestId] != fingerprint)
        throw StateError('Return key conflict.');
      return _state.returns.firstWhere((r) => r.id == requestId);
    }
    final receipt = _state.receipt(receiptId);
    final prior = _state.returned(receiptId);
    if (requestId.trim().isEmpty ||
        quantity <= 0 ||
        reason.trim().isEmpty ||
        prior + quantity > receipt.quantity)
      throw ArgumentError(
        'Return requires available received quantity and reason.',
      );
    final batch = inventory.snapshot.batches.firstWhere(
      (b) => b.id == receipt.batchId,
    );
    if (quantity > batch.quantity)
      throw StateError('Received lot no longer contains that quantity.');
    final credit =
        (receipt.amountMinor * (prior + quantity) ~/ receipt.quantity) -
        (receipt.amountMinor * prior ~/ receipt.quantity);
    final supplierId = _state.order(receipt.orderId).supplierId;
    if (credit > _state.payable(supplierId))
      throw StateError(
        'Credit exceeds unpaid balance; paid-invoice credit workflow is not enabled.',
      );
    final result = PurchaseReturn(
      requestId,
      receiptId,
      quantity,
      credit,
      reason.trim(),
      at,
    );
    final next = ProcurementSnapshot(
      suppliers: _state.suppliers,
      orders: _state.orders,
      receipts: _state.receipts,
      returns: [..._state.returns, result],
      payments: _state.payments,
    );
    inventory.adjustStock(
      batch.id,
      -quantity,
      'Supplier return $requestId: ${reason.trim()}',
      at,
    );
    _state = next;
    _returnKeys[requestId] = fingerprint;
    return result;
  }

  @override
  void recordPayment(SupplierPayment payment) {
    _state.supplier(payment.supplierId);
    if (payment.id.trim().isEmpty ||
        payment.reference.trim().isEmpty ||
        payment.amountMinor <= 0 ||
        payment.amountMinor > _state.payable(payment.supplierId) ||
        _state.payments.any(
          (p) =>
              p.id == payment.id ||
              (p.supplierId == payment.supplierId &&
                  p.reference == payment.reference),
        ))
      throw ArgumentError(
        'Unique demo payment within outstanding balance required.',
      );
    _replace(payments: [..._state.payments, payment]);
  }
}
