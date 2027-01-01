import '../packages/core/lib/backend.dart';
import '../packages/core/lib/connected_read.dart';

const org = '10000000-0000-4000-8000-000000000001';
const branch = '20000000-0000-4000-8000-000000000001';
const user = '30000000-0000-4000-8000-000000000001';
const id = '40000000-0000-4000-8000-000000000001';
const other = '50000000-0000-4000-8000-000000000001';
int passed = 0;
void check(bool condition) {
  if (!condition) throw StateError('Check ${passed + 1} failed');
  passed++;
}

Future<void> reject(Future<void> Function() action) async {
  try {
    await action();
  } catch (_) {
    passed++;
    return;
  }
  throw StateError('Expected failure');
}

class Fake implements BackendGateway {
  List<Map<String, Object?>> rows = [];
  bool fail = false;
  String? table;
  Map<String, Object?>? filters;
  int? offset, limit;
  @override
  Future<Object?> rpc(String name, Map<String, Object?> params) =>
      throw StateError('Read only');
  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    required Map<String, Object?> equals,
    required int offset,
    required int limit,
  }) async {
    this.table = table;
    filters = equals;
    this.offset = offset;
    this.limit = limit;
    if (fail) throw StateError('Backend failed');
    return rows;
  }
}

Future<void> main() async {
  final fake = Fake();
  final repository = ConnectedReadRepository(fake);
  final listing = <String, Object?>{
    'id': id,
    'organization_id': org,
    'sku': 'SYNTH',
    'name': 'Synthetic item',
    'price_minor': 15000,
    'requires_prescription': true,
    'active': true,
    'retail_enabled': true,
  };
  fake.rows = [listing];
  final result = await repository.retailCatalog(offset: 10, limit: 5);
  check(result.single.priceMinor == 15000);
  check(result.single.requiresPrescription);
  check(
    fake.table == 'medicines' &&
        fake.filters!['retail_enabled'] == true &&
        fake.filters!['active'] == true,
  );
  check(fake.offset == 10 && fake.limit == 5);
  await reject(() async {
    result.clear();
  });
  for (final invalid in [
    {'active': false},
    {'retail_enabled': false},
    {'price_minor': -1},
    {'price_minor': 1.5},
    {'requires_prescription': null},
    {'id': 'invalid'},
  ]) {
    fake.rows = [
      {...listing, ...invalid},
    ];
    await reject(() async {
      await repository.retailCatalog();
    });
  }
  final batch = <String, Object?>{
    'id': id,
    'organization_id': org,
    'branch_id': branch,
    'medicine_id': other,
    'lot': 'SYNTHETIC',
    'expiry': '2030-01-01',
    'quantity': 20,
    'reserved': 3,
    'status': 'quarantined',
  };
  fake.rows = [batch];
  final batches = await repository.inventory(org, branch);
  check(batches.single.unreserved == 17);
  check(batches.single.state == BatchState.quarantined);
  check(
    fake.filters!['organization_id'] == org &&
        fake.filters!['branch_id'] == branch,
  );
  for (final invalid in [
    {'branch_id': other},
    {'organization_id': other},
    {'reserved': 21},
    {'quantity': -1},
    {'expiry': '2030-02-31'},
    {'status': 'unknown'},
  ]) {
    fake.rows = [
      {...batch, ...invalid},
    ];
    await reject(() async {
      await repository.inventory(org, branch);
    });
  }
  final order = <String, Object?>{
    'id': id,
    'organization_id': org,
    'branch_id': branch,
    'customer_id': user,
    'total_minor': 1000,
    'requires_prescription': true,
    'created_at': '2026-12-29T00:00:00Z',
    'status': 'pending_verification',
    'payment_method': 'cod',
  };
  fake.rows = [order];
  final orders = await repository.customerOrders(user);
  check(orders.single.state == CustomerOrderState.pendingVerification);
  check(fake.filters!['customer_id'] == user && fake.table == 'orders');
  for (final invalid in [
    {'customer_id': other},
    {'status': 'confirmed'},
    {'status': 'delivered'},
    {'total_minor': null},
    {'payment_method': 'card'},
  ]) {
    fake.rows = [
      {...order, ...invalid},
    ];
    await reject(() async {
      await repository.customerOrders(user);
    });
  }
  await reject(() async {
    await repository.customerOrders('invalid');
  });
  await reject(() async {
    await repository.retailCatalog(limit: 101);
  });
  fake.rows = [];
  check((await repository.customerOrders(user)).isEmpty);
  fake.fail = true;
  await reject(() async {
    await repository.retailCatalog();
  });
  print('PASS: $passed Phase 6 typed read contract checks');
}
