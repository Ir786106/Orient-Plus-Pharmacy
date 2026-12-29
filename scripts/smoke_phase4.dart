import '../packages/core/lib/access_control.dart';
import '../packages/core/lib/audit.dart';
import '../packages/core/lib/workforce.dart';
import '../packages/core/lib/operations.dart';
import '../packages/core/lib/stock_transfers.dart';
import '../packages/core/lib/attendance.dart';
import '../packages/core/lib/system_admin.dart';

int n = 0;
void check(bool ok, String message) {
  if (!ok) throw StateError(message);
  n++;
}

void rejects(void Function() f, String message) {
  try {
    f();
  } catch (_) {
    n++;
    return;
  }
  throw StateError('Expected rejection: $message');
}

void main() {
  final now = DateTime(2026, 12, 29, 9);
  final policy = AccessPolicy(),
      owner = Actor('OWNER', StaffRole.owner, []),
      approver = Actor('APPROVER', StaffRole.superAdmin, []),
      main = Actor('MAIN-MGR', StaffRole.branchManager, [mainBranchId]),
      north = Actor('NORTH-MGR', StaffRole.branchManager, ['BR-NORTH']),
      cash = Actor('CASH', StaffRole.cashier, [mainBranchId]);
  final audit = AuditLedger(policy),
      w = WorkforceRepository(policy, audit),
      stock = DemoOperationsRepository(today: now),
      t = TransferRepository(stock, w, policy, audit);
  check(policy.allows(owner, Permission.roles), 'owner');
  check(!policy.allows(main, Permission.branches), 'organization denied');
  check(
    !policy.allows(main, Permission.inventory, branch: 'BR-NORTH'),
    'cross branch',
  );
  check(
    !policy.allows(owner, Permission.review, branch: mainBranchId),
    'clinical owner denied',
  );
  check(
    !policy.allows(
      Actor('PH', StaffRole.pharmacist, [mainBranchId]),
      Permission.review,
      branch: mainBranchId,
    ),
    'unqualified',
  );
  check(
    policy.allows(
      Actor('PH', StaffRole.pharmacist, [
        mainBranchId,
      ], qualifiedPharmacist: true),
      Permission.review,
      branch: mainBranchId,
    ),
    'qualified',
  );
  rejects(() => policy.assignRole(owner, owner.id, StaffRole.cashier), 'self');
  rejects(
    () => policy.assignRole(approver, 'X', StaffRole.cashier),
    'role admin',
  );
  rejects(
    () => policy.assignRole(owner, 'X', StaffRole.superAdmin),
    'escalation',
  );
  check(w.branches(main).single.id == mainBranchId, 'branch filter');
  rejects(
    () => w.saveBranch(
      main,
      const BranchRecord(
        id: 'BR-X',
        code: 'X1',
        name: 'Demo',
        address: 'Demo',
        contact: 'Demo',
        hours: '9-5',
      ),
      now,
    ),
    'branch creation',
  );
  rejects(
    () => w.saveBranch(
      owner,
      const BranchRecord(
        id: 'BR-X',
        code: 'MAIN',
        name: 'Demo',
        address: 'Demo',
        contact: 'Demo',
        hours: '9-5',
      ),
      now,
    ),
    'duplicate code',
  );
  final id = w.nextEmployeeId();
  EmployeeRecord employee({
    bool active = true,
    String branch = mainBranchId,
    StaffRole role = StaffRole.cashier,
    String name = 'Demo employee',
  }) => EmployeeRecord(
    id: id,
    name: name,
    department: 'Retail',
    designation: 'Cashier',
    branchId: branch,
    role: role,
    joined: now,
    contact: 'Demo only',
    active: active,
  );
  rejects(() => w.saveEmployee(main, employee(), now), 'role assignment');
  rejects(
    () => w.saveEmployee(owner, employee(branch: 'INVALID'), now),
    'invalid branch',
  );
  rejects(() => w.saveEmployee(owner, employee(name: ''), now), 'invalid name');
  w.saveEmployee(owner, employee(), now);
  check(w.nextEmployeeId() != id, 'unique generated');
  check(
    w.employees(main).single.id == id && w.employees(north).isEmpty,
    'employee scope',
  );
  rejects(
    () => w.saveEmployee(main, employee(role: StaffRole.accountant), now),
    'role change',
  );
  final b = stock.snapshot.batches.firstWhere(
    (b) => b.availableAt(now) && b.quantity >= 5,
  );
  final original = b.quantity;
  stock.reserveDemo(b.id, original - 4, now);
  void create(
    String id,
    int q, {
    String? batch,
    String dest = 'BR-NORTH',
    Actor? actor,
  }) => t.create(
    actor ?? owner,
    id: id,
    source: mainBranchId,
    destination: dest,
    batchId: batch ?? b.id,
    quantity: q,
    reason: 'Demo redistribution',
    at: now,
  );
  rejects(() => create('BAD', 0), 'zero');
  rejects(() => create('BAD', 5), 'reserved protection');
  rejects(() => create('BAD', 1, dest: mainBranchId), 'same branch');
  rejects(() => create('BAD', 1, batch: 'B-EXPIRED'), 'expired');
  rejects(() => create('BAD', 1, batch: 'B-QUARANTINE'), 'quarantine');
  rejects(() => create('BAD', 1, actor: cash), 'unauthorized');
  rejects(() => t.inventory(main, 'BR-NORTH'), 'inventory scope');
  create('T1', 4);
  rejects(() => t.dispatch(owner, 'T1', 'D1', now), 'approval');
  t.transition(owner, 'T1', TransferStatus.pendingApproval, now);
  rejects(
    () => t.transition(owner, 'T1', TransferStatus.approved, now),
    'self approval',
  );
  t.transition(approver, 'T1', TransferStatus.approved, now);
  t.dispatch(owner, 'T1', 'D1', now);
  t.dispatch(owner, 'T1', 'D1', now);
  check(
    stock.transferBatch(b.id).quantity == original - 4,
    'idempotent dispatch',
  );
  check(t.inventory(owner, 'BR-NORTH').batches.isEmpty, 'no pre receipt');
  rejects(
    () => t.dispatch(owner, 'T1', 'D2', now),
    'duplicate dispatch different key',
  );
  rejects(
    () => t.transition(owner, 'T1', TransferStatus.cancelled, now),
    'cannot cancel dispatched',
  );
  rejects(() => t.receive(main, 'T1', 'R1', 1, now), 'receiver scope');
  rejects(() => t.receive(north, 'T1', 'R1', 5, now), 'over receipt');
  rejects(
    () => t.reportDiscrepancy(main, 'T1', 'missing', now),
    'discrepancy scope',
  );
  t.reportDiscrepancy(north, 'T1', 'Demo packaging mismatch', now);
  check(
    t.discrepancies(north, 'T1').length == 1 &&
        t.list(north).single.inTransit == 4,
    'discrepancy does not mutate stock',
  );
  t.receive(north, 'T1', 'R1', 2, now);
  t.receive(north, 'T1', 'R1', 2, now);
  check(t.list(north).single.inTransit == 2, 'partial and retry');
  rejects(() => t.receive(north, 'T1', 'R1', 1, now), 'key conflict');
  t.receive(north, 'T1', 'R2', 2, now);
  final got = t.inventory(north, 'BR-NORTH').batches.single;
  check(
    got.quantity == 4 &&
        got.lot == b.lot &&
        got.expiry == b.expiry &&
        got.unitCostMinor == b.unitCostMinor,
    'provenance',
  );
  check(
    stock.snapshot.batches.every((x) => x.branchId == mainBranchId),
    'legacy isolation',
  );
  check(
    stock.transferBatch(b.id).quantity + got.quantity == original,
    'conservation',
  );
  check(t.list(owner).single.status == TransferStatus.received, 'complete');
  check(
    stock.snapshot.available(b.medicineId, now) == 0,
    'reservation excluded',
  );
  rejects(
    () => stock.adjustStock(b.id, -1, 'Demo', now),
    'reservation adjustment',
  );
  final priced = InventoryBatch(
    id: 'B-COST',
    medicineId: b.medicineId,
    lot: 'COST-LOT',
    expiry: now.add(const Duration(days: 2)),
    quantity: 3,
    warehouse: 'Main branch',
    unitCostMinor: 12345,
  );
  stock.receiveBatch(priced, now);
  create('T2', 3, batch: priced.id);
  t.transition(owner, 'T2', TransferStatus.pendingApproval, now);
  t.transition(approver, 'T2', TransferStatus.approved, now);
  t.dispatch(owner, 'T2', 'D3', now);
  t.receive(north, 'T2', 'R3', 1, now);
  final costLot = t
      .inventory(north, 'BR-NORTH')
      .batches
      .firstWhere((x) => x.lot == priced.lot);
  check(costLot.unitCostMinor == 12345, 'known cost preserved');
  rejects(
    () => t.receive(north, 'T2', 'R4', 2, now.add(const Duration(days: 3))),
    'shipment expires before receipt',
  );
  check(
    t.list(owner).firstWhere((x) => x.id == 'T2').inTransit == 2,
    'expired shipment remains unresolved',
  );
  check(
    t
            .inventory(north, 'BR-NORTH')
            .batches
            .firstWhere((x) => x.lot == priced.lot)
            .quantity ==
        1,
    'invalid receipt has no movement',
  );

  final ar = AttendanceRepository(w, policy, audit),
      shift = Shift(
        'SHIFT1',
        id,
        mainBranchId,
        now.add(const Duration(hours: 13)),
        now.add(const Duration(hours: 21)),
      );
  ar.saveShift(owner, shift, now);
  rejects(
    () => ar.saveShift(
      owner,
      Shift(
        'SHIFT2',
        id,
        mainBranchId,
        shift.start.add(const Duration(hours: 1)),
        shift.end,
      ),
      now,
    ),
    'overlap',
  );
  rejects(() => ar.checkOut(owner, 'SHIFT1', shift.end), 'no checkin');
  ar.checkIn(owner, 'SHIFT1', shift.start);
  rejects(() => ar.checkIn(owner, 'SHIFT1', shift.start), 'duplicate');
  ar.checkOut(owner, 'SHIFT1', shift.end);
  check(
    ar.record(owner, 'SHIFT1')!.worked == const Duration(hours: 8),
    'overnight',
  );
  final l = LeaveRequest(
    'L1',
    id,
    mainBranchId,
    now.add(const Duration(days: 2)),
    now.add(const Duration(days: 3)),
  );
  ar.requestLeave(owner, l, now);
  rejects(() => ar.decideLeave(cash, 'L1', true, now), 'leave approval');
  ar.decideLeave(approver, 'L1', true, now);
  check(ar.leaves(owner).single.status == LeaveStatus.approved, 'leave');
  w.saveEmployee(owner, employee(active: false), now);
  check(!w.employees(owner).single.active, 'deactivated');
  rejects(() => w.saveEmployee(owner, employee(), now), 'reactivation');
  final notices = NoticeCenter(policy),
      notice = Notice(
        'N1',
        NoticeCategory.transfer,
        mainBranchId,
        StaffRole.branchManager,
        'T1',
        now,
      );
  notices.publish(notice);
  notices.publish(notice);
  check(
    notices.unread(main) == 1 &&
        notices.visible(north).isEmpty &&
        notices.visible(owner).isEmpty,
    'target and duplicate',
  );
  rejects(() => notices.mark(north, 'N1'), 'read unauthorized');
  notices.markAll(main);
  check(notices.unread(main) == 0, 'read');
  notices.mute(main, NoticeCategory.transfer, true);
  check(notices.visible(main).isEmpty, 'mute');
  rejects(() => notices.mute(main, NoticeCategory.security, true), 'security');
  final settings = SettingsRepository(policy, audit);
  rejects(
    () => settings.save(main, const OrganizationSettings(), now),
    'settings unauthorized',
  );
  rejects(
    () => settings.save(owner, const OrganizationSettings(expiryDays: 0), now),
    'settings validation',
  );
  settings.save(
    owner,
    const OrganizationSettings(appearance: Appearance.dark),
    now,
  );
  check(settings.value.appearance == Appearance.dark, 'settings');
  final events = audit.events(owner);
  check(
    events.any((e) => e.actorId == approver.id && e.action == 'approved'),
    'actor attribution',
  );
  rejects(() => events.clear(), 'immutable audit');
  rejects(() => audit.events(cash, branch: mainBranchId), 'audit access');
  rejects(
    () => audit.record(
      owner,
      'workforce',
      'edit',
      'patient name@example.com',
      now,
    ),
    'unsafe identifier',
  );
  print('PASS: $n Phase 4 smoke checks');
}
