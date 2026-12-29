import 'access_control.dart';
import 'audit.dart';

class BranchRecord {
  const BranchRecord({
    required this.id,
    required this.code,
    required this.name,
    required this.address,
    required this.contact,
    required this.hours,
    this.licenseRef = '',
    this.managerId,
    this.active = true,
  });
  final String id, code, name, address, contact, hours, licenseRef;
  final String? managerId;
  final bool active;
}

enum EmploymentType { permanent, partTime, contract }

class EmployeeRecord {
  const EmployeeRecord({
    required this.id,
    required this.name,
    required this.department,
    required this.designation,
    required this.branchId,
    required this.role,
    required this.joined,
    required this.contact,
    this.emergencyContact = '',
    this.documentRef = '',
    this.type = EmploymentType.permanent,
    this.active = true,
  });
  final String id,
      name,
      department,
      designation,
      branchId,
      contact,
      emergencyContact,
      documentRef;
  final StaffRole role;
  final DateTime joined;
  final EmploymentType type;
  final bool active;
}

class WorkforceRepository {
  WorkforceRepository(this.policy, this.audit);
  final AccessPolicy policy;
  final AuditLedger audit;
  final Map<String, BranchRecord> _branches = {
    mainBranchId: const BranchRecord(
      id: mainBranchId,
      code: 'MAIN',
      name: 'Sahiwal demo branch',
      address: 'Synthetic main location',
      contact: 'Demo contact',
      hours: '09:00–21:00',
    ),
    'BR-NORTH': const BranchRecord(
      id: 'BR-NORTH',
      code: 'NORTH',
      name: 'North demo branch',
      address: 'Synthetic north location',
      contact: 'Demo contact',
      hours: '09:00–21:00',
    ),
  };
  final Map<String, EmployeeRecord> _employees = {};
  int _sequence = 0;
  bool activeBranch(String id) => _branches[id]?.active ?? false;
  List<BranchRecord> branches(Actor actor) => List.unmodifiable(
    _branches.values.where(
      (b) =>
          policy.allows(actor, Permission.branches, branch: b.id) ||
          policy.allows(actor, Permission.transferView, branch: b.id),
    ),
  );
  List<EmployeeRecord> employees(Actor actor) => List.unmodifiable(
    _employees.values.where(
      (e) => policy.allows(actor, Permission.workforce, branch: e.branchId),
    ),
  );
  EmployeeRecord employee(String id) =>
      _employees[id] ?? (throw StateError('Unknown employee'));
  void saveBranch(Actor actor, BranchRecord b, DateTime at) {
    policy.require(actor, Permission.branches);
    if (!RegExp(r'^[A-Z0-9-]{2,40}$').hasMatch(b.id) ||
        !RegExp(r'^[A-Z0-9-]{2,20}$').hasMatch(b.code) ||
        [b.name, b.address, b.contact, b.hours].any((s) => s.trim().isEmpty) ||
        _branches.values.any((x) => x.id != b.id && x.code == b.code))
      throw ArgumentError('Invalid or duplicate branch');
    if (b.id == mainBranchId && !b.active)
      throw StateError('Default ledger branch cannot be deactivated');
    if (!b.active)
      throw StateError(
        'Branch closure needs stock and workforce reconciliation',
      );
    if (b.managerId != null) {
      final m = employee(b.managerId!);
      if (!m.active || m.branchId != b.id || m.role != StaffRole.branchManager)
        throw StateError(
          'Manager must be an active branch manager in this branch',
        );
    }
    audit.record(actor, 'branches', 'save', b.id, at, branch: b.id);
    _branches[b.id] = b;
  }

  String nextEmployeeId() {
    String id;
    do {
      id = 'EMP-${++_sequence}';
    } while (_employees.containsKey(id));
    return id;
  }

  void saveEmployee(Actor actor, EmployeeRecord e, DateTime at) {
    policy.require(actor, Permission.workforce, branch: e.branchId);
    final old = _employees[e.id];
    if (old != null)
      policy.require(actor, Permission.workforce, branch: old.branchId);
    if (!RegExp(r'^EMP-[0-9]+$').hasMatch(e.id) ||
        [
          e.name,
          e.department,
          e.designation,
          e.contact,
        ].any((v) => v.trim().isEmpty) ||
        e.joined.isAfter(at) ||
        !activeBranch(e.branchId))
      throw ArgumentError('Invalid employee details');
    if (old == null || old.role != e.role || old.branchId != e.branchId)
      policy.assignRole(actor, e.id, e.role);
    if (e.id == actor.id) throw StateError('Self modification denied');
    if (old != null && !old.active && e.active)
      throw StateError('Reactivation requires separate approval');
    if (_branches.values.any(
      (b) =>
          b.managerId == e.id &&
          (!e.active ||
              e.branchId != b.id ||
              e.role != StaffRole.branchManager),
    ))
      throw StateError('Reassign branch manager first');
    audit.record(
      actor,
      'workforce',
      old == null ? 'create' : 'edit',
      e.id,
      at,
      branch: e.branchId,
    );
    _employees[e.id] = e;
  }
}
