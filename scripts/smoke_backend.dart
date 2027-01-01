import '../packages/core/lib/backend.dart';

int checks = 0;
void check(bool ok, String label) {
  if (!ok) throw StateError(label);
  checks++;
}

Future<void> rejects(Future<void> Function() run) async {
  try {
    await run();
  } catch (_) {
    checks++;
    return;
  }
  throw StateError('Expected rejection');
}

class FakeGateway implements BackendGateway {
  String? lastFunction;
  Map<String, Object?>? lastParams;
  Object? response = '12345678-1234-1234-1234-123456789012';
  bool fail = false;
  @override
  Future<Object?> rpc(String function, Map<String, Object?> parameters) async {
    lastFunction = function;
    lastParams = parameters;
    if (fail) throw StateError('backend unavailable');
    return response;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    required Map<String, Object?> equals,
    required int offset,
    required int limit,
  }) async {
    lastFunction = table;
    lastParams = equals;
    if (fail) throw StateError('backend unavailable');
    return [];
  }
}

Future<void> main() async {
  final mock = BackendConfig(mode: BackendMode.mock);
  check(mock.label.contains('Synthetic'), 'mock label');
  await rejects(() async {
    BackendConfig(mode: BackendMode.mock, url: 'http://localhost:54321');
  });
  await rejects(() async {
    BackendConfig(
      mode: BackendMode.local,
      url: 'https://remote.example',
      publicKey: 'sb_publishable_test',
    );
  });
  await rejects(() async {
    BackendConfig(
      mode: BackendMode.remote,
      url: 'http://remote.example',
      publicKey: 'sb_publishable_test',
    );
  });
  await rejects(() async {
    BackendConfig(
      mode: BackendMode.remote,
      url: 'https://remote.example',
      publicKey: 'sb_secret_test',
    );
  });
  await rejects(() async {
    BackendConfig(mode: BackendMode.local, url: 'http://localhost:54321');
  });
  final local = BackendConfig(
    mode: BackendMode.local,
    url: 'http://127.0.0.1:54321',
    publicKey: 'sb_publishable_test',
  );
  check(local.mode == BackendMode.local, 'local mode');
  final gateway = FakeGateway(),
      repo = ConnectedRepository(gateway),
      key = '12345678-1234-1234-1234-123456789012';
  await rejects(() async {
    TransferLineInput('batch', 0);
  });
  await rejects(() async {
    OrderLineInput('medicine', 101);
  });
  await rejects(() async {
    await repo.createTransfer(
      organization: 'org',
      source: 'a',
      destination: 'a',
      lines: [TransferLineInput('batch', 1)],
      requestKey: key,
    );
  });
  await rejects(() async {
    await repo.createTransfer(
      organization: 'org',
      source: 'a',
      destination: 'b',
      lines: [TransferLineInput('batch', 1), TransferLineInput('batch', 2)],
      requestKey: key,
    );
  });
  check(
    await repo.createTransfer(
          organization: 'org',
          source: 'a',
          destination: 'b',
          lines: [TransferLineInput('b1', 2), TransferLineInput('b2', 3)],
          requestKey: key,
        ) ==
        key,
    'response UUID',
  );
  check(
    gateway.lastFunction == 'create_transfer' &&
        (gateway.lastParams!['p_items'] as List).length == 2,
    'multi item payload',
  );
  await rejects(() async {
    await repo.approveTransfer('org', 'transfer', 'invalid');
  });
  await repo.receiveTransferItem('org', 'transfer', 'item', 2, key);
  check(
    gateway.lastFunction == 'receive_transfer_item' &&
        gateway.lastParams!['p_quantity'] == 2,
    'receipt contract',
  );
  await repo.createOrder(
    organization: 'org',
    branch: 'a',
    address: 'address',
    lines: [OrderLineInput('med', 1)],
    requestKey: key,
  );
  check(
    gateway.lastFunction == 'create_order' &&
        !gateway.lastParams!.containsKey('price'),
    'server pricing',
  );
  await rejects(() async {
    await repo.listBatches('org', 'a', limit: 101);
  });
  await repo.listBatches('org', 'a');
  check(gateway.lastParams!['branch_id'] == 'a', 'branch filter');
  gateway.response = 'not a UUID';
  await rejects(() async {
    await repo.cancelOrder('org', 'order', key);
  });
  gateway.fail = true;
  await rejects(() async {
    await repo.listBatches('org', 'a');
  });
  print('PASS: $checks Phase 5 backend contract checks');
}
