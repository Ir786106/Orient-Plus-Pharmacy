import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/procurement.dart';
import 'package:orient_core/access_control.dart';

import 'administration_state.dart';
import 'operations_state.dart';

final procurementRepositoryProvider = Provider<ProcurementRepository>(
  (ref) => DemoProcurementRepository(ref.watch(operationsRepositoryProvider)),
);
final procurementProvider =
    StateNotifierProvider<ProcurementController, ProcurementSnapshot>(
      (ref) => ProcurementController(
        ref.watch(procurementRepositoryProvider),
        () => ref.read(operationsProvider.notifier).refresh(),
        () => ref
            .read(administrationProvider)
            .policy
            .require(
              ref.read(actorProvider),
              Permission.procurement,
              branch: mainBranchId,
            ),
        (action, id) => recordLegacyEvent(ref, 'procurement', action, id),
      ),
    );

class ProcurementController extends StateNotifier<ProcurementSnapshot> {
  ProcurementController(
    this.repository,
    this.refreshInventory,
    this.authorize,
    this.record,
  ) : super(repository.snapshot);
  final ProcurementRepository repository;
  final void Function() refreshInventory, authorize;
  final void Function(String, String) record;
  void perform(void Function(ProcurementRepository) action) {
    authorize();
    final before = state;
    action(repository);
    state = repository.snapshot;
    refreshInventory();
    for (final s in state.suppliers) {
      if (!before.suppliers.contains(s)) record('supplierSave', s.id);
    }
    for (final o in state.orders) {
      if (!before.orders.contains(o)) record(o.status.name, o.id);
    }
    for (final r in state.receipts) {
      if (!before.receipts.contains(r)) record('receive', r.id);
    }
    for (final r in state.returns) {
      if (!before.returns.contains(r)) record('return', r.id);
    }
    for (final p in state.payments) {
      if (!before.payments.contains(p)) record('payment', p.id);
    }
  }
}
