import 'access_control.dart';
import 'backend.dart';

enum WorkspaceRole {
  customer,
  owner,
  superAdmin,
  branchManager,
  pharmacist,
  cashier,
  inventoryManager,
  procurementOfficer,
  accountant,
  hrManager,
  customerSupport,
  deliveryManager,
  deliveryRider,
  auditor;

  String get label => switch (this) {
    customer => 'Customer',
    owner => 'Owner',
    superAdmin => 'Super Admin',
    branchManager => 'Branch Manager',
    pharmacist => 'Pharmacist',
    cashier => 'Cashier',
    inventoryManager => 'Inventory Manager',
    procurementOfficer => 'Procurement Officer',
    accountant => 'Accountant',
    hrManager => 'HR Manager',
    customerSupport => 'Customer Support',
    deliveryManager => 'Delivery Manager',
    deliveryRider => 'Delivery Rider',
    auditor => 'Auditor',
  };
  String get code => switch (this) {
    superAdmin => 'super_admin',
    branchManager => 'branch_manager',
    inventoryManager => 'inventory_manager',
    procurementOfficer => 'procurement_officer',
    hrManager => 'hr_manager',
    customerSupport => 'customer_support',
    deliveryManager => 'delivery_manager',
    deliveryRider => 'delivery_rider',
    _ => name,
  };
  StaffRole get staffRole => StaffRole.values.byName(name);
  bool get organizationWide => this == owner || this == superAdmin;
  String get landing => switch (this) {
    customer => '/home',
    owner || superAdmin => '/dashboard',
    pharmacist => '/review',
    cashier => '/pos',
    inventoryManager => '/inventory',
    accountant => '/finance',
    hrManager => '/employees',
    procurementOfficer => '/purchases',
    auditor => '/audit',
    _ => '/workspace',
  };
}

class WorkspaceScope {
  const WorkspaceScope(this.userId, this.role, this.organization, this.branch);
  final String userId;
  final WorkspaceRole role;
  final String? organization, branch;
  String get key => '$userId|${role.code}|$organization|$branch';
}

bool hasWorkspace(
  Iterable<WorkspaceScope> assignments,
  WorkspaceScope requested,
) => assignments.any((scope) => scope.key == requested.key);

/// RLS-visible identity and assignments only. Revoked staff never fall back to retail.
class WorkspaceRepository {
  WorkspaceRepository(this.gateway);
  final BackendGateway gateway;
  static final _id = RegExp(
    r'^[a-fA-F0-9]{8}-(?:[a-fA-F0-9]{4}-){3}[a-fA-F0-9]{12}$',
  );
  Future<List<Map<String, Object?>>> _read(
    String table,
    Map<String, Object?> filters,
  ) async {
    final rows = await gateway.query(
      table,
      equals: filters,
      offset: 0,
      limit: 100,
    );
    if (rows.length >= 100) throw StateError('Scope requires paging');
    return rows;
  }

  Future<List<WorkspaceScope>> resolve(AuthIdentity identity) async {
    final user = identity.userId;
    if (!_id.hasMatch(user)) throw StateError('Invalid identity');
    final profiles = await _read('profiles', {'id': user});
    if (profiles.length != 1 || profiles.single['id'] != user) return [];
    final memberships = await _read('memberships', {'user_id': user});
    final roles = await _read('user_role_assignments', {'user_id': user});
    if (memberships.isEmpty && roles.isEmpty) {
      // Existing backend represents retail customers by authenticated profiles without staff memberships.
      return [WorkspaceScope(user, WorkspaceRole.customer, null, null)];
    }
    final result = <WorkspaceScope>[];
    for (final assignment in roles) {
      if (assignment['user_id'] != user || assignment['active'] != true)
        continue;
      final org = assignment['organization_id'];
      final branch = assignment['branch_id'];
      if (org is! String ||
          !_id.hasMatch(org) ||
          !memberships.any(
            (m) =>
                m['user_id'] == user &&
                m['organization_id'] == org &&
                m['active'] == true,
          ))
        continue;
      final matches = WorkspaceRole.values.where(
        (r) => r != WorkspaceRole.customer && r.code == assignment['role_code'],
      );
      if (matches.isEmpty) continue;
      final role = matches.single;
      if (role.organizationWide
          ? branch != null
          : branch is! String || !_id.hasMatch(branch))
        continue;
      final orgs = await _read('organizations', {'id': org, 'active': true});
      if (!orgs.any((o) => o['id'] == org && o['active'] == true)) continue;
      if (branch is String) {
        final branches = await _read('branches', {
          'id': branch,
          'organization_id': org,
          'active': true,
        });
        if (!branches.any(
          (b) =>
              b['id'] == branch &&
              b['organization_id'] == org &&
              b['active'] == true,
        ))
          continue;
      }
      final scope = WorkspaceScope(user, role, org, branch as String?);
      if (!hasWorkspace(result, scope)) result.add(scope);
    }
    return List.unmodifiable(result);
  }
}
