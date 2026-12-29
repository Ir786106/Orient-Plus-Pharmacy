import 'access_control.dart';
import 'audit.dart';
import 'workforce.dart';

class Shift {
  const Shift(this.id, this.employeeId, this.branchId, this.start, this.end);
  final String id, employeeId, branchId;
  final DateTime start, end;
}

class AttendanceRecord {
  const AttendanceRecord(this.shiftId, this.inAt, [this.outAt]);
  final String shiftId;
  final DateTime inAt;
  final DateTime? outAt;
  Duration? get worked => outAt?.difference(inAt);
}

enum LeaveStatus { pending, approved, rejected }

class LeaveRequest {
  const LeaveRequest(
    this.id,
    this.employeeId,
    this.branchId,
    this.start,
    this.end, {
    this.status = LeaveStatus.pending,
  });
  final String id, employeeId, branchId;
  final DateTime start, end;
  final LeaveStatus status;
}

class AttendanceRepository {
  AttendanceRepository(this.workforce, this.policy, this.audit);
  final WorkforceRepository workforce;
  final AccessPolicy policy;
  final AuditLedger audit;
  final Map<String, Shift> _shifts = {};
  final Map<String, AttendanceRecord> _records = {};
  final Map<String, LeaveRequest> _leaves = {};
  List<Shift> shifts(Actor a) => List.unmodifiable(
    _shifts.values.where(
      (s) => policy.allows(a, Permission.attendance, branch: s.branchId),
    ),
  );
  List<LeaveRequest> leaves(Actor a) => List.unmodifiable(
    _leaves.values.where(
      (s) => policy.allows(a, Permission.attendance, branch: s.branchId),
    ),
  );
  AttendanceRecord? record(Actor a, String id) {
    final s = _shifts[id] ?? (throw StateError('Unknown shift'));
    policy.require(a, Permission.attendance, branch: s.branchId);
    return _records[id];
  }

  void saveShift(Actor a, Shift s, DateTime at) {
    policy.require(a, Permission.attendance, branch: s.branchId);
    final e = workforce.employee(s.employeeId);
    final old = _shifts[s.id];
    if (old != null)
      policy.require(a, Permission.attendance, branch: old.branchId);
    if (!e.active ||
        e.branchId != s.branchId ||
        !s.start.isBefore(s.end) ||
        s.end.difference(s.start) > const Duration(hours: 24) ||
        _records.containsKey(s.id) ||
        _shifts.values.any(
          (x) =>
              x.id != s.id &&
              x.employeeId == s.employeeId &&
              x.start.isBefore(s.end) &&
              s.start.isBefore(x.end),
        ) ||
        _leaves.values.any(
          (l) =>
              l.employeeId == s.employeeId &&
              l.status == LeaveStatus.approved &&
              l.start.isBefore(s.end) &&
              s.start.isBefore(l.end),
        ))
      throw StateError('Invalid or overlapping shift');
    audit.record(a, 'attendance', 'schedule', s.id, at, branch: s.branchId);
    _shifts[s.id] = s;
  }

  void checkIn(Actor a, String id, DateTime at) {
    final s = _shifts[id]!;
    policy.require(a, Permission.attendance, branch: s.branchId);
    if (!workforce.employee(s.employeeId).active ||
        _records.containsKey(id) ||
        at.isBefore(s.start.subtract(const Duration(hours: 1))) ||
        !at.isBefore(s.end))
      throw StateError('Invalid or duplicate check-in');
    audit.record(a, 'attendance', 'checkIn', id, at, branch: s.branchId);
    _records[id] = AttendanceRecord(id, at);
  }

  void checkOut(Actor a, String id, DateTime at) {
    final s = _shifts[id]!;
    policy.require(a, Permission.attendance, branch: s.branchId);
    final r = _records[id];
    if (r == null ||
        r.outAt != null ||
        !at.isAfter(r.inAt) ||
        at.difference(r.inAt) > const Duration(hours: 24))
      throw StateError('Invalid checkout');
    audit.record(a, 'attendance', 'checkOut', id, at, branch: s.branchId);
    _records[id] = AttendanceRecord(id, r.inAt, at);
  }

  void requestLeave(Actor a, LeaveRequest l, DateTime at) {
    policy.require(a, Permission.attendance, branch: l.branchId);
    final e = workforce.employee(l.employeeId);
    if (_leaves.containsKey(l.id) ||
        !e.active ||
        e.branchId != l.branchId ||
        !l.start.isBefore(l.end) ||
        l.status != LeaveStatus.pending)
      throw StateError('Invalid leave');
    audit.record(a, 'attendance', 'leaveRequest', l.id, at, branch: l.branchId);
    _leaves[l.id] = l;
  }

  void decideLeave(Actor a, String id, bool approve, DateTime at) {
    final l = _leaves[id]!;
    policy.require(a, Permission.leaveApprove, branch: l.branchId);
    if (l.status != LeaveStatus.pending ||
        a.id == l.employeeId ||
        (approve &&
            _shifts.values.any(
              (s) =>
                  s.employeeId == l.employeeId &&
                  s.start.isBefore(l.end) &&
                  l.start.isBefore(s.end),
            )))
      throw StateError('Leave conflict or unauthorized decision');
    audit.record(
      a,
      'attendance',
      approve ? 'leaveApprove' : 'leaveReject',
      id,
      at,
      branch: l.branchId,
    );
    _leaves[id] = LeaveRequest(
      l.id,
      l.employeeId,
      l.branchId,
      l.start,
      l.end,
      status: approve ? LeaveStatus.approved : LeaveStatus.rejected,
    );
  }
}
