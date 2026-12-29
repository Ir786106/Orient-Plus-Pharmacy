import 'orient_core.dart';
import 'access_control.dart';

enum BatchCondition { saleable, quarantine, recalled }

enum DemoPayment { cash, cardPreview }

class MedicineRecord {
  const MedicineRecord({
    required this.id,
    required this.name,
    required this.category,
    required this.brand,
    required this.generic,
    required this.manufacturer,
    required this.barcode,
    required this.priceMinor,
    required this.reorderLevel,
    required this.requiresPrescription,
  });
  final String id, name, category, brand, generic, manufacturer, barcode;
  final int priceMinor, reorderLevel;
  final bool requiresPrescription;
}

class InventoryBatch {
  const InventoryBatch({
    required this.id,
    required this.medicineId,
    required this.lot,
    required this.expiry,
    required this.quantity,
    required this.warehouse,
    this.condition = BatchCondition.saleable,
    this.branchId = mainBranchId,
    this.reserved = 0,
    this.unitCostMinor,
  });
  final String id, medicineId, lot, warehouse;
  final DateTime expiry;
  final int quantity;
  final BatchCondition condition;
  final String branchId;
  final int reserved;
  final int? unitCostMinor;
  int get free => quantity - reserved;
  bool expiredAt(DateTime day) => !DateTime(
    expiry.year,
    expiry.month,
    expiry.day,
  ).isAfter(DateTime(day.year, day.month, day.day));
  bool availableAt(DateTime day) =>
      condition == BatchCondition.saleable && !expiredAt(day);
  InventoryBatch withQuantity(int value) => InventoryBatch(
    id: id,
    medicineId: medicineId,
    lot: lot,
    expiry: expiry,
    quantity: value,
    warehouse: warehouse,
    condition: condition,
    branchId: branchId,
    reserved: reserved,
    unitCostMinor: unitCostMinor,
  );
}

class StockEvent {
  const StockEvent(this.batchId, this.delta, this.reason, this.at);
  final String batchId, reason;
  final int delta;
  final DateTime at;
}

class SaleLine {
  const SaleLine(
    this.medicineId,
    this.name,
    this.quantity,
    this.unitPriceMinor,
  );
  final String medicineId, name;
  final int quantity, unitPriceMinor;
  int get totalMinor => quantity * unitPriceMinor;
}

class SaleAllocation {
  const SaleAllocation(this.batchId, this.quantity);
  final String batchId;
  final int quantity;
}

class RefundRecord {
  const RefundRecord(this.saleId, this.amountMinor, this.reason, this.at);
  final String saleId, reason;
  final int amountMinor;
  final DateTime at;
}

class SaleReceipt {
  SaleReceipt({
    required this.id,
    required this.at,
    required this.customerLabel,
    required List<SaleLine> lines,
    required List<SaleAllocation> allocations,
    required this.discountMinor,
    required this.taxMinor,
    required this.payment,
  }) : lines = List.unmodifiable(lines),
       allocations = List.unmodifiable(allocations);
  final String id, customerLabel;
  final DateTime at;
  final List<SaleLine> lines;
  final List<SaleAllocation> allocations;
  final int discountMinor, taxMinor;
  final DemoPayment payment;
  int get subtotalMinor => lines.fold(0, (sum, item) => sum + item.totalMinor);
  int get totalMinor => subtotalMinor - discountMinor + taxMinor;
}

class SaleQuote {
  const SaleQuote(this.subtotalMinor, this.discountMinor, this.taxMinor);
  final int subtotalMinor, discountMinor, taxMinor;
  int get totalMinor => subtotalMinor - discountMinor + taxMinor;
}

SaleQuote calculateDemoQuote(int subtotal, int discountBps, int taxBps) {
  if (subtotal < 0 ||
      discountBps < 0 ||
      discountBps > 10000 ||
      taxBps < 0 ||
      taxBps > 10000) {
    throw ArgumentError('Invalid amount or percentage');
  }
  final discount = (subtotal * discountBps + 5000) ~/ 10000;
  final tax = ((subtotal - discount) * taxBps + 5000) ~/ 10000;
  return SaleQuote(subtotal, discount, tax);
}

class OperationsSnapshot {
  OperationsSnapshot({
    required List<MedicineRecord> medicines,
    required List<InventoryBatch> batches,
    required List<StockEvent> movements,
    required List<SaleReceipt> sales,
    List<RefundRecord> refunds = const [],
  }) : medicines = List.unmodifiable(medicines),
       batches = List.unmodifiable(batches),
       movements = List.unmodifiable(movements),
       sales = List.unmodifiable(sales),
       refunds = List.unmodifiable(refunds);
  final List<MedicineRecord> medicines;
  final List<InventoryBatch> batches;
  final List<StockEvent> movements;
  final List<SaleReceipt> sales;
  final List<RefundRecord> refunds;
  MedicineRecord medicine(String id) => medicines.firstWhere((m) => m.id == id);
  int available(String id, DateTime day) => batches
      .where((b) => b.medicineId == id && b.availableAt(day))
      .fold(0, (n, b) => n + b.free);
  int get grossRevenueMinor => sales.fold(0, (n, r) => n + r.totalMinor);
  int get revenueMinor =>
      grossRevenueMinor - refunds.fold(0, (n, r) => n + r.amountMinor);
  bool refunded(String saleId) => refunds.any((r) => r.saleId == saleId);
  List<MedicineRecord> search(String query) {
    final q = query.trim().toLowerCase();
    return medicines
        .where(
          (m) =>
              '${m.name} ${m.id} ${m.brand} ${m.generic} ${m.manufacturer} ${m.category} ${m.barcode}'
                  .toLowerCase()
                  .contains(q),
        )
        .toList();
  }
}

abstract interface class OperationsRepository {
  OperationsSnapshot get snapshot;
  void saveMedicine(MedicineRecord record);
  void receiveBatch(InventoryBatch batch, DateTime at);
  void adjustStock(String batchId, int delta, String reason, DateTime at);
  void blockBatch(
    String batchId,
    BatchCondition condition,
    String reason,
    DateTime at,
  );
  RefundRecord refundSale(String saleId, String reason, DateTime at);
  SaleReceipt checkout({
    required String requestId,
    required Map<String, int> quantities,
    required String customerLabel,
    required int discountBps,
    required int taxBps,
    required DemoPayment payment,
    required DateTime at,
  });
}

/// In-memory single-branch simulation. Never use for actual dispensing or payment.
class DemoOperationsRepository implements OperationsRepository {
  DemoOperationsRepository({DateTime? today}) {
    final day = today ?? DateTime.now();
    final source = const DemoCatalogRepository().products();
    _data = OperationsSnapshot(
      medicines: [
        for (final p in source)
          MedicineRecord(
            id: p.id,
            name: p.name,
            category: p.category,
            brand: 'Orient Demo',
            generic: 'Demo reference ${p.id}',
            manufacturer: 'Fictional supplier',
            barcode: '890000${p.id.substring(1)}',
            priceMinor: p.priceMinor,
            reorderLevel: 10,
            requiresPrescription: p.requiresPrescription,
          ),
      ],
      batches: [
        for (final p in source.where((p) => p.stock > 0))
          InventoryBatch(
            id: 'B-${p.id}',
            medicineId: p.id,
            lot: 'LOT-${p.id}',
            expiry: day.add(Duration(days: p.id == 'P003' ? 25 : 210)),
            quantity: p.stock,
            warehouse: 'Main branch',
          ),
        InventoryBatch(
          id: 'B-EXPIRED',
          medicineId: 'P001',
          lot: 'DEMO-EXPIRED',
          expiry: day.subtract(const Duration(days: 3)),
          quantity: 5,
          warehouse: 'Main branch',
        ),
        InventoryBatch(
          id: 'B-QUARANTINE',
          medicineId: 'P002',
          lot: 'DEMO-HOLD',
          expiry: day.add(const Duration(days: 80)),
          quantity: 4,
          warehouse: 'Main branch',
          condition: BatchCondition.quarantine,
        ),
      ],
      movements: [],
      sales: [],
    );
  }
  late OperationsSnapshot _data;
  final Map<String, String> _requestFingerprints = {};
  @override
  OperationsSnapshot get snapshot => branchSnapshot(mainBranchId);
  OperationsSnapshot branchSnapshot(String branchId) {
    final batches = _data.batches.where((b) => b.branchId == branchId).toList();
    final ids = batches.map((b) => b.id).toSet();
    return OperationsSnapshot(
      medicines: _data.medicines,
      batches: batches,
      movements: _data.movements.where((e) => ids.contains(e.batchId)).toList(),
      sales: branchId == mainBranchId ? _data.sales : [],
      refunds: branchId == mainBranchId ? _data.refunds : [],
    );
  }

  InventoryBatch transferBatch(String id) =>
      _data.batches.firstWhere((b) => b.id == id);
  void reserveDemo(String id, int quantity, DateTime at) {
    final b = transferBatch(id);
    if (quantity < 0 || quantity > b.quantity || !b.availableAt(at))
      throw StateError('Invalid reservation');
    final next = InventoryBatch(
      id: b.id,
      medicineId: b.medicineId,
      lot: b.lot,
      expiry: b.expiry,
      quantity: b.quantity,
      warehouse: b.warehouse,
      branchId: b.branchId,
      condition: b.condition,
      reserved: quantity,
      unitCostMinor: b.unitCostMinor,
    );
    _replace(
      batches: [for (final item in _data.batches) item.id == id ? next : item],
    );
  }

  void dispatchTransfer(
    String batchId,
    String branch,
    int quantity,
    String reference,
    DateTime at,
  ) {
    final b = transferBatch(batchId);
    if (b.branchId != branch ||
        !b.availableAt(at) ||
        quantity <= 0 ||
        quantity > b.free)
      throw StateError('Insufficient transferable stock');
    _replace(
      batches: [
        for (final item in _data.batches)
          item.id == batchId ? b.withQuantity(b.quantity - quantity) : item,
      ],
      movements: [
        ..._data.movements,
        StockEvent(batchId, -quantity, 'Transfer dispatch $reference', at),
      ],
    );
  }

  void receiveTransfer(
    InventoryBatch source,
    String destination,
    int quantity,
    String reference,
    DateTime at,
  ) {
    final current = transferBatch(source.id);
    if (source.branchId == destination ||
        quantity <= 0 ||
        !source.availableAt(at) ||
        !current.availableAt(at))
      throw StateError(
        'Transfer requires eligible stock; reconcile blocked or expired shipment',
      );
    final matches = _data.batches
        .where(
          (b) =>
              b.branchId == destination &&
              b.medicineId == source.medicineId &&
              b.lot == source.lot,
        )
        .toList();
    if (matches.length > 1) throw StateError('Ambiguous destination lot');
    final existing = matches.isEmpty ? null : matches.single;
    if (existing != null &&
        (!existing.availableAt(at) ||
            existing.expiry != source.expiry ||
            existing.unitCostMinor != source.unitCostMinor))
      throw StateError('Destination lot details conflict');
    final id = existing?.id ?? 'TRANSFER-$reference';
    if (existing == null && _data.batches.any((b) => b.id == id))
      throw StateError('Duplicate transfer batch ID');
    final next =
        existing?.withQuantity(existing.quantity + quantity) ??
        InventoryBatch(
          id: id,
          medicineId: source.medicineId,
          lot: source.lot,
          expiry: source.expiry,
          quantity: quantity,
          warehouse: 'Branch stock',
          branchId: destination,
          unitCostMinor: source.unitCostMinor,
        );
    _replace(
      batches: [
        for (final b in _data.batches)
          if (b.id != id) b,
        next,
      ],
      movements: [
        ..._data.movements,
        StockEvent(id, quantity, 'Transfer receipt $reference', at),
      ],
    );
  }

  void _replace({
    List<MedicineRecord>? medicines,
    List<InventoryBatch>? batches,
    List<StockEvent>? movements,
    List<SaleReceipt>? sales,
    List<RefundRecord>? refunds,
  }) {
    _data = OperationsSnapshot(
      medicines: medicines ?? _data.medicines,
      batches: batches ?? _data.batches,
      movements: movements ?? _data.movements,
      sales: sales ?? _data.sales,
      refunds: refunds ?? _data.refunds,
    );
  }

  @override
  void saveMedicine(MedicineRecord record) {
    if ([
          record.id,
          record.name,
          record.category,
          record.barcode,
          record.brand,
          record.generic,
          record.manufacturer,
        ].any((v) => v.trim().isEmpty) ||
        record.priceMinor < 0 ||
        record.reorderLevel < 0)
      throw ArgumentError(
        'Complete required fields and use nonnegative amounts.',
      );
    if (_data.medicines.any(
      (m) => m.id != record.id && m.barcode == record.barcode,
    ))
      throw StateError('Barcode is already in use.');
    final next = [..._data.medicines];
    final index = next.indexWhere((m) => m.id == record.id);
    if (index >= 0 &&
        next[index].requiresPrescription &&
        !record.requiresPrescription) {
      throw StateError('Rx classification cannot be downgraded in a demo.');
    }
    if (index < 0) {
      next.add(record);
    } else {
      next[index] = record;
    }
    _replace(medicines: next);
  }

  @override
  void receiveBatch(InventoryBatch batch, DateTime at) {
    _data.medicine(batch.medicineId);
    if (batch.id.trim().isEmpty ||
        batch.lot.trim().isEmpty ||
        batch.warehouse.trim().isEmpty ||
        batch.quantity <= 0 ||
        batch.reserved != 0 ||
        batch.branchId != mainBranchId ||
        batch.expiredAt(at)) {
      throw ArgumentError(
        'Batch must have a future expiry, lot, location and positive quantity.',
      );
    }
    if (_data.batches.any(
      (b) =>
          b.id == batch.id ||
          (b.medicineId == batch.medicineId &&
              b.lot == batch.lot &&
              b.branchId == batch.branchId &&
              b.warehouse == batch.warehouse),
    )) {
      throw StateError('Batch already exists.');
    }
    _replace(
      batches: [..._data.batches, batch],
      movements: [
        ..._data.movements,
        StockEvent(batch.id, batch.quantity, 'Receiving', at),
      ],
    );
  }

  @override
  void adjustStock(String batchId, int delta, String reason, DateTime at) {
    final batch = _data.batches.firstWhere((b) => b.id == batchId);
    if (delta == 0 ||
        reason.trim().isEmpty ||
        batch.branchId != mainBranchId ||
        batch.quantity + delta < batch.reserved)
      throw ArgumentError('Valid quantity and adjustment reason required.');
    if (delta > 0 && !batch.availableAt(at))
      throw StateError('Blocked or expired batch cannot be increased.');
    _replace(
      batches: [
        for (final b in _data.batches)
          b.id == batchId ? b.withQuantity(b.quantity + delta) : b,
      ],
      movements: [
        ..._data.movements,
        StockEvent(batchId, delta, reason.trim(), at),
      ],
    );
  }

  @override
  SaleReceipt checkout({
    required String requestId,
    required Map<String, int> quantities,
    required String customerLabel,
    required int discountBps,
    required int taxBps,
    required DemoPayment payment,
    required DateTime at,
  }) {
    if (requestId.trim().isEmpty ||
        quantities.isEmpty ||
        customerLabel.trim().isEmpty)
      throw ArgumentError('Sale requires an ID, customer label and items.');
    final ids = quantities.keys.toList()..sort();
    final fingerprint = Uri(
      queryParameters: {
        'customer': customerLabel,
        'discount': '$discountBps',
        'tax': '$taxBps',
        'payment': payment.name,
        for (final id in ids) 'item:$id': '${quantities[id]}',
      },
    ).query;
    if (_requestFingerprints.containsKey(requestId)) {
      if (_requestFingerprints[requestId] != fingerprint)
        throw StateError('Request key already used for different sale.');
      return _data.sales.firstWhere((r) => r.id == requestId);
    }
    final lines = <SaleLine>[];
    final next = [..._data.batches];
    final events = <StockEvent>[];
    final allocations = <SaleAllocation>[];
    for (final id in ids) {
      final medicine = _data.medicine(id);
      final qty = quantities[id]!;
      if (medicine.requiresPrescription)
        throw StateError('Prescription items are blocked in demo POS.');
      if (qty <= 0 || qty > snapshot.available(id, at))
        throw StateError('Insufficient eligible stock for ${medicine.name}.');
      lines.add(SaleLine(id, medicine.name, qty, medicine.priceMinor));
      final eligible =
          next
              .where(
                (b) =>
                    b.branchId == mainBranchId &&
                    b.medicineId == id &&
                    b.availableAt(at) &&
                    b.free > 0,
              )
              .toList()
            ..sort((a, b) {
              final byExpiry = a.expiry.compareTo(b.expiry);
              return byExpiry != 0 ? byExpiry : a.id.compareTo(b.id);
            });
      var remaining = qty;
      for (final batch in eligible) {
        if (remaining == 0) break;
        final used = remaining < batch.free ? remaining : batch.free;
        final index = next.indexWhere((b) => b.id == batch.id);
        next[index] = batch.withQuantity(batch.quantity - used);
        events.add(StockEvent(batch.id, -used, 'Demo POS $requestId', at));
        allocations.add(SaleAllocation(batch.id, used));
        remaining -= used;
      }
      if (remaining != 0) throw StateError('Allocation failed.');
    }
    final quote = calculateDemoQuote(
      lines.fold(0, (sum, l) => sum + l.totalMinor),
      discountBps,
      taxBps,
    );
    final receipt = SaleReceipt(
      id: requestId,
      at: at,
      customerLabel: customerLabel,
      lines: lines,
      allocations: allocations,
      discountMinor: quote.discountMinor,
      taxMinor: quote.taxMinor,
      payment: payment,
    );
    _replace(
      batches: next,
      movements: [..._data.movements, ...events],
      sales: [..._data.sales, receipt],
    );
    _requestFingerprints[requestId] = fingerprint;
    return receipt;
  }

  @override
  void blockBatch(
    String batchId,
    BatchCondition condition,
    String reason,
    DateTime at,
  ) {
    final batch = _data.batches.firstWhere((b) => b.id == batchId);
    if (batch.branchId != mainBranchId ||
        condition == BatchCondition.saleable ||
        reason.trim().isEmpty ||
        batch.condition == BatchCondition.recalled ||
        batch.condition == condition) {
      throw StateError(
        'Only a reason-coded new quarantine or recall is allowed.',
      );
    }
    final blocked = InventoryBatch(
      id: batch.id,
      medicineId: batch.medicineId,
      lot: batch.lot,
      expiry: batch.expiry,
      quantity: batch.quantity,
      warehouse: batch.warehouse,
      condition: condition,
      branchId: batch.branchId,
      reserved: batch.reserved,
      unitCostMinor: batch.unitCostMinor,
    );
    _replace(
      batches: [for (final b in _data.batches) b.id == batchId ? blocked : b],
      movements: [
        ..._data.movements,
        StockEvent(batchId, 0, '${condition.name}: ${reason.trim()}', at),
      ],
    );
  }

  @override
  RefundRecord refundSale(String saleId, String reason, DateTime at) {
    final sale = _data.sales.firstWhere((r) => r.id == saleId);
    if (reason.trim().isEmpty || _data.refunded(saleId))
      throw StateError('A reason and an unrefunded receipt are required.');
    final returned = <InventoryBatch>[];
    final events = <StockEvent>[];
    for (final a in sale.allocations) {
      final original = _data.batches.firstWhere((b) => b.id == a.batchId);
      final id = 'RETURN-$saleId-${original.id}';
      returned.add(
        InventoryBatch(
          id: id,
          medicineId: original.medicineId,
          lot: 'RETURN-${original.lot}-$saleId',
          expiry: original.expiry,
          quantity: a.quantity,
          warehouse: original.warehouse,
          branchId: original.branchId,
          unitCostMinor: original.unitCostMinor,
          condition: BatchCondition.quarantine,
        ),
      );
      events.add(
        StockEvent(id, a.quantity, 'Demo return quarantine $saleId', at),
      );
    }
    final refund = RefundRecord(saleId, sale.totalMinor, reason.trim(), at);
    _replace(
      batches: [..._data.batches, ...returned],
      movements: [..._data.movements, ...events],
      refunds: [..._data.refunds, refund],
    );
    return refund;
  }
}
