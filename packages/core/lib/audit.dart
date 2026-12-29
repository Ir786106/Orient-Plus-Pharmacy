import 'access_control.dart';

class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.actorId,
    required this.role,
    required this.module,
    required this.action,
    required this.entityId,
    required this.at,
    this.branch,
    this.outcome = 'success',
  });
  final String id, actorId, module, action, entityId, outcome;
  final StaffRole role;
  final DateTime at;
  final String? branch;
  String get organizationId => demoOrganizationId;
  String get correlationId => id;
}

/// Structured identifiers only; no free-text contact information, credentials or clinical notes.
class AuditLedger {
  final List<AuditEvent> _events = [];
  final AccessPolicy policy;
  AuditLedger(this.policy);
  void record(
    Actor actor,
    String module,
    String action,
    String entityId,
    DateTime at, {
    String? branch,
  }) {
    for (final field in [
      actor.id,
      module,
      action,
      entityId,
      if (branch != null) branch,
    ]) {
      if (!RegExp(r'^[A-Za-z0-9_.:-]{1,100}$').hasMatch(field))
        throw ArgumentError('Unsafe audit identifier');
    }
    _events.add(
      AuditEvent(
        id: 'AUD-${_events.length + 1}',
        actorId: actor.id,
        role: actor.role,
        module: module,
        action: action,
        entityId: entityId,
        at: at,
        branch: branch,
      ),
    );
  }

  List<AuditEvent> events(Actor actor, {String? branch}) {
    policy.require(actor, Permission.audit, branch: branch);
    return List.unmodifiable(
      _events.where((e) => branch == null || e.branch == branch),
    );
  }
}
