import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/access_control.dart';
import 'package:orient_core/audit.dart';
import 'package:orient_core/attendance.dart';
import 'package:orient_core/operations.dart';
import 'package:orient_core/workforce.dart';
import 'package:orient_core/stock_transfers.dart';
import 'package:orient_core/system_admin.dart';

import 'operations_state.dart';

final legacyActorSwitcherProvider = Provider<bool>((ref) => true);
final demoActors = [
  Actor('DEMO-OWNER', StaffRole.owner, []),
  Actor('DEMO-APPROVER', StaffRole.superAdmin, []),
];
final actorProvider = StateProvider<Actor>((ref) => demoActors.first);
final administrationProvider = Provider<Administration>(
  (ref) => Administration(
    ref.watch(operationsRepositoryProvider) as DemoOperationsRepository,
  ),
);
final administrationRevision = StateProvider<int>((ref) => 0);

class Administration {
  Administration(this.stock) {
    audit = AuditLedger(policy);
    workforce = WorkforceRepository(policy, audit);
    transfers = TransferRepository(stock, workforce, policy, audit);
    attendance = AttendanceRepository(workforce, policy, audit);
    settings = SettingsRepository(policy, audit);
  }
  final DemoOperationsRepository stock;
  final policy = AccessPolicy();
  late final AuditLedger audit;
  late final WorkforceRepository workforce;
  late final TransferRepository transfers;
  late final AttendanceRepository attendance;
  late final SettingsRepository settings;
  late final notices = NoticeCenter(policy);
  void refreshNotices(Actor a) {
    if (!policy.allows(a, Permission.audit)) return;
    for (final event in audit.events(a)) {
      final category = switch (event.module) {
        'transfers' => NoticeCategory.transfer,
        'attendance' => NoticeCategory.leave,
        'workforce' => NoticeCategory.employee,
        _ => NoticeCategory.administrative,
      };
      notices.publish(
        Notice(
          event.id,
          category,
          event.branch ?? mainBranchId,
          null,
          event.entityId,
          event.at,
        ),
      );
    }
  }
}

void refreshAdministration(WidgetRef ref) {
  ref.read(administrationProvider).refreshNotices(ref.read(actorProvider));
  ref.read(administrationRevision.notifier).state++;
  ref.read(operationsProvider.notifier).refresh();
}

void recordLegacyEvent(Ref ref, String module, String action, String id) {
  final admin = ref.read(administrationProvider),
      actor = ref.read(actorProvider);
  // Identifier-only audit; reject arbitrary free text rather than logging it.
  if (!RegExp(r'^[A-Za-z0-9_.:-]{1,100}$').hasMatch(id)) id = 'REDACTED-ID';
  admin.audit.record(
    actor,
    module,
    action,
    id,
    DateTime.now(),
    branch: mainBranchId,
  );
  admin.refreshNotices(actor);
  ref.read(administrationRevision.notifier).state++;
}
