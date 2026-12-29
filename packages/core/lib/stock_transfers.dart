import 'access_control.dart';
import 'audit.dart';
import 'operations.dart';
import 'workforce.dart';

enum TransferStatus {
  draft,
  pendingApproval,
  approved,
  dispatched,
  inTransit,
  partiallyReceived,
  received,
  rejected,
  cancelled,
}

class StockTransfer {
  const StockTransfer({
    required this.id,
    required this.source,
    required this.destination,
    required this.batch,
    required this.quantity,
    required this.reason,
    required this.created,
    required this.creator,
    this.status = TransferStatus.draft,
    this.received = 0,
  });
  final String id, source, destination, reason, creator;
  final InventoryBatch batch;
  final int quantity, received;
  final DateTime created;
  final TransferStatus status;
  int get inTransit =>
      [
        TransferStatus.dispatched,
        TransferStatus.inTransit,
        TransferStatus.partiallyReceived,
      ].contains(status)
      ? quantity - received
      : 0;
  StockTransfer update(TransferStatus status, {int? received}) => StockTransfer(
    id: id,
    source: source,
    destination: destination,
    batch: batch,
    quantity: quantity,
    reason: reason,
    created: created,
    creator: creator,
    status: status,
    received: received ?? this.received,
  );
}

class TransferRepository {
  TransferRepository(this.stock, this.workforce, this.policy, this.audit);
  final DemoOperationsRepository stock;
  final WorkforceRepository workforce;
  final AccessPolicy policy;
  final AuditLedger audit;
  final Map<String, StockTransfer> _items = {};
  final Map<String, String> _keys = {};
  final Map<String, List<String>> _discrepancies = {};
  List<String> discrepancies(Actor a, String id) {
    final t = _get(id);
    if (!policy.allows(a, Permission.transferView, branch: t.source) &&
        !policy.allows(a, Permission.transferView, branch: t.destination))
      throw StateError('Access denied');
    return List.unmodifiable(_discrepancies[id] ?? []);
  }

  void reportDiscrepancy(Actor a, String id, String reason, DateTime at) {
    final t = _get(id);
    policy.require(a, Permission.transferReceive, branch: t.destination);
    if (t.inTransit <= 0 || reason.trim().isEmpty || reason.length > 300)
      throw StateError('Invalid discrepancy');
    audit.record(a, 'transfers', 'discrepancy', id, at, branch: t.destination);
    (_discrepancies[id] ??= []).add(reason.trim());
  }

  List<StockTransfer> list(Actor a) => List.unmodifiable(
    _items.values.where(
      (t) =>
          policy.allows(a, Permission.transferView, branch: t.source) ||
          policy.allows(a, Permission.transferView, branch: t.destination),
    ),
  );
  OperationsSnapshot inventory(Actor a, String branch) {
    policy.require(a, Permission.transferView, branch: branch);
    if (!workforce.activeBranch(branch)) throw StateError('Unknown branch');
    final data = stock.branchSnapshot(branch);
    return OperationsSnapshot(
      medicines: data.medicines,
      batches: data.batches,
      movements: data.movements,
      sales: policy.allows(a, Permission.pos, branch: branch) ? data.sales : [],
      refunds: policy.allows(a, Permission.finance, branch: branch)
          ? data.refunds
          : [],
    );
  }

  void create(
    Actor a, {
    required String id,
    required String source,
    required String destination,
    required String batchId,
    required int quantity,
    required String reason,
    required DateTime at,
  }) {
    policy.require(a, Permission.transferCreate, branch: source);
    final b = stock.transferBatch(batchId);
    if (!RegExp(r'^[A-Za-z0-9-]{1,64}$').hasMatch(id) ||
        _items.containsKey(id) ||
        source == destination ||
        !workforce.activeBranch(source) ||
        !workforce.activeBranch(destination) ||
        b.branchId != source ||
        !b.availableAt(at) ||
        quantity <= 0 ||
        quantity > b.free ||
        reason.trim().isEmpty)
      throw StateError('Invalid transfer request');
    audit.record(a, 'transfers', 'create', id, at, branch: source);
    _items[id] = StockTransfer(
      id: id,
      source: source,
      destination: destination,
      batch: b,
      quantity: quantity,
      reason: reason,
      created: at,
      creator: a.id,
    );
  }

  StockTransfer _get(String id) =>
      _items[id] ?? (throw StateError('Unknown transfer'));
  void transition(Actor a, String id, TransferStatus target, DateTime at) {
    final t = _get(id);
    final allowed = switch (target) {
      TransferStatus.pendingApproval => t.status == TransferStatus.draft,
      TransferStatus.approved ||
      TransferStatus.rejected => t.status == TransferStatus.pendingApproval,
      TransferStatus.inTransit => t.status == TransferStatus.dispatched,
      TransferStatus.cancelled => [
        TransferStatus.draft,
        TransferStatus.pendingApproval,
        TransferStatus.approved,
      ].contains(t.status),
      _ => false,
    };
    final p = switch (target) {
      TransferStatus.approved ||
      TransferStatus.rejected => Permission.transferApprove,
      TransferStatus.inTransit => Permission.transferDispatch,
      _ => Permission.transferCreate,
    };
    policy.require(a, p, branch: t.source);
    if (!allowed || (p == Permission.transferApprove && a.id == t.creator))
      throw StateError('Invalid transition or self approval');
    audit.record(a, 'transfers', target.name, id, at, branch: t.source);
    _items[id] = t.update(target);
  }

  bool _retry(String key, String fingerprint) {
    if (!RegExp(r'^[A-Za-z0-9-]{1,64}$').hasMatch(key))
      throw ArgumentError('Invalid request key');
    if (!_keys.containsKey(key)) return false;
    if (_keys[key] != fingerprint) throw StateError('Request key conflict');
    return true;
  }

  void dispatch(Actor a, String id, String key, DateTime at) {
    final t = _get(id);
    policy.require(a, Permission.transferDispatch, branch: t.source);
    final f = 'dispatch|$id|${a.id}';
    if (_retry(key, f)) return;
    if (t.status != TransferStatus.approved ||
        !workforce.activeBranch(t.destination))
      throw StateError('Transfer not approved');
    stock.dispatchTransfer(t.batch.id, t.source, t.quantity, id, at);
    _items[id] = t.update(TransferStatus.dispatched);
    _keys[key] = f;
    audit.record(a, 'transfers', 'dispatch', id, at, branch: t.source);
  }

  void receive(Actor a, String id, String key, int quantity, DateTime at) {
    final t = _get(id);
    policy.require(a, Permission.transferReceive, branch: t.destination);
    final f = 'receive|$id|${a.id}|$quantity';
    if (_retry(key, f)) return;
    if (t.inTransit <= 0 ||
        quantity <= 0 ||
        quantity > t.inTransit ||
        !workforce.activeBranch(t.destination))
      throw StateError('Invalid receipt quantity or status');
    stock.receiveTransfer(t.batch, t.destination, quantity, id, at);
    final n = t.received + quantity;
    _items[id] = t.update(
      n == t.quantity
          ? TransferStatus.received
          : TransferStatus.partiallyReceived,
      received: n,
    );
    _keys[key] = f;
    audit.record(a, 'transfers', 'receive', id, at, branch: t.destination);
  }
}
