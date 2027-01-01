import '../packages/core/lib/backend.dart';
import '../packages/core/lib/workspaces.dart';

const user = '30000000-0000-4000-8000-000000000001';
const org = '10000000-0000-4000-8000-000000000001';
const branch = '20000000-0000-4000-8000-000000000001';
const other = '20000000-0000-4000-8000-000000000002';
int count = 0;
void check(bool ok) {
  if (!ok) throw StateError('Check ${count + 1} failed');
  count++;
}

class Fake implements BackendGateway {
  final tables = <String, List<Map<String, Object?>>>{
    'profiles': [
      {'id': user},
    ],
    'memberships': [],
    'user_role_assignments': [],
    'organizations': [
      {'id': org, 'active': true},
    ],
    'branches': [
      {'id': branch, 'organization_id': org, 'active': true},
    ],
  };
  @override
  Future<Object?> rpc(String f, Map<String, Object?> p) =>
      throw StateError('No RPC');
  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    required Map<String, Object?> equals,
    required int offset,
    required int limit,
  }) async => tables[table]!
      .where((row) => equals.entries.every((e) => row[e.key] == e.value))
      .toList();
  void member(bool active) => tables['memberships'] = [
    {'user_id': user, 'organization_id': org, 'active': active},
  ];
  void assign(
    WorkspaceRole role, {
    String? scope = branch,
    bool active = true,
  }) => tables['user_role_assignments']!.add({
    'user_id': user,
    'organization_id': org,
    'branch_id': scope,
    'role_code': role.code,
    'active': active,
  });
}

Future<void> main() async {
  final f = Fake(), identity = AuthIdentity(user);
  final r = WorkspaceRepository(f);
  check((await r.resolve(identity)).single.role == WorkspaceRole.customer);
  f.member(true);
  check((await r.resolve(identity)).isEmpty);
  for (final role in WorkspaceRole.values.where(
    (r) => r != WorkspaceRole.customer,
  )) {
    f.tables['user_role_assignments']!.clear();
    f.assign(role, scope: role.organizationWide ? null : branch);
    final scope = (await r.resolve(identity)).single;
    check(scope.role == role);
    check(scope.branch == (role.organizationWide ? null : branch));
    check(role.landing.startsWith('/'));
  }
  f.tables['user_role_assignments']!.clear();
  f.assign(WorkspaceRole.cashier);
  f.assign(WorkspaceRole.accountant);
  f.assign(WorkspaceRole.cashier);
  final scopes = await r.resolve(identity);
  check(scopes.length == 2);
  check(
    hasWorkspace(
      scopes,
      WorkspaceScope(user, WorkspaceRole.cashier, org, branch),
    ),
  );
  check(
    !hasWorkspace(scopes, WorkspaceScope(user, WorkspaceRole.owner, org, null)),
  );
  check(
    !hasWorkspace(
      scopes,
      WorkspaceScope(user, WorkspaceRole.cashier, org, other),
    ),
  );
  f.member(false);
  check((await r.resolve(identity)).isEmpty);
  f.member(true);
  f.tables['user_role_assignments']!.clear();
  f.assign(WorkspaceRole.cashier, active: false);
  check((await r.resolve(identity)).isEmpty);
  f.assign(WorkspaceRole.owner);
  check((await r.resolve(identity)).isEmpty);
  f.assign(WorkspaceRole.cashier, scope: other);
  check((await r.resolve(identity)).isEmpty);
  f.assign(WorkspaceRole.cashier);
  f.tables['branches']!.single['active'] = false;
  check((await r.resolve(identity)).isEmpty);
  f.tables['branches']!.single['active'] = true;
  f.tables['organizations']!.single['active'] = false;
  check((await r.resolve(identity)).isEmpty);
  f.tables['profiles']!.clear();
  check((await r.resolve(identity)).isEmpty);
  print('Workspace routing: $count/$count checks passed');
}
