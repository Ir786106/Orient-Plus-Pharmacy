import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/operations.dart';
import 'package:orient_core/access_control.dart';

import 'administration_state.dart';

final operationsRepositoryProvider = Provider<OperationsRepository>(
  (ref) => DemoOperationsRepository(),
);
final operationsProvider =
    StateNotifierProvider<OperationsController, OperationsSnapshot>(
      (ref) => OperationsController(
        ref.watch(operationsRepositoryProvider),
        (permission) => ref
            .read(administrationProvider)
            .policy
            .require(ref.read(actorProvider), permission, branch: mainBranchId),
        (module, action, id) => recordLegacyEvent(ref, module, action, id),
      ),
    );

class OperationsController extends StateNotifier<OperationsSnapshot> {
  OperationsController(this.repository, this.authorize, this.record)
    : super(repository.snapshot);
  final OperationsRepository repository;
  final void Function(Permission) authorize;
  final void Function(String, String, String) record;
  void refresh() => state = repository.snapshot;
  void save(MedicineRecord medicine) {
    authorize(Permission.catalog);
    repository.saveMedicine(medicine);
    refresh();
    record('catalog', 'save', medicine.id);
  }

  void receive(InventoryBatch batch) {
    authorize(Permission.inventory);
    repository.receiveBatch(batch, DateTime.now());
    refresh();
    record('inventory', 'receive', batch.id);
  }

  void adjust(String id, int delta, String reason) {
    authorize(Permission.inventory);
    repository.adjustStock(id, delta, reason, DateTime.now());
    refresh();
    record('inventory', 'adjust', id);
  }

  SaleReceipt checkout({
    required String id,
    required Map<String, int> quantities,
    required String customer,
    required int discountBps,
    required int taxBps,
    required DemoPayment payment,
  }) {
    authorize(Permission.pos);
    final existing = repository.snapshot.sales.any((s) => s.id == id);
    final result = repository.checkout(
      requestId: id,
      quantities: quantities,
      customerLabel: customer,
      discountBps: discountBps,
      taxBps: taxBps,
      payment: payment,
      at: DateTime.now(),
    );
    refresh();
    if (!existing) record('pos', 'sale', id);
    return result;
  }

  void block(String batchId, BatchCondition condition, String reason) {
    authorize(Permission.inventory);
    repository.blockBatch(batchId, condition, reason, DateTime.now());
    refresh();
    record('inventory', condition.name, batchId);
  }

  void refund(String saleId, String reason) {
    authorize(Permission.pos);
    repository.refundSale(saleId, reason, DateTime.now());
    refresh();
    record('pos', 'refund', saleId);
  }
}
