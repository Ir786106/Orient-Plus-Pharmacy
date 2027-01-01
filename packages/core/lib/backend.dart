enum BackendMode { mock, local, remote }

/// A client public key only. No service-role or secret key is allowed.
class BackendConfig {
  BackendConfig({required this.mode, String? url, String? publicKey})
    : url = url == null || url.isEmpty ? null : Uri.parse(url),
      publicKey = publicKey == null || publicKey.isEmpty ? null : publicKey {
    if (mode == BackendMode.mock) {
      if (this.url != null || this.publicKey != null) {
        throw ArgumentError(
          'Mock mode must not contain connection configuration',
        );
      }
      return;
    }
    final endpoint = this.url;
    final key = this.publicKey;
    if (endpoint == null ||
        key == null ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasFragment ||
        endpoint.hasQuery ||
        (endpoint.path.isNotEmpty && endpoint.path != '/')) {
      throw ArgumentError('Valid endpoint and public key required');
    }
    if (!key.startsWith('sb_publishable_')) {
      // Legacy JWT keys are deliberately not accepted: avoid service-role confusion.
      throw ArgumentError('Use a Supabase publishable key, never a secret key');
    }
    if (mode == BackendMode.local) {
      if (!{'localhost', '127.0.0.1', '::1'}.contains(endpoint.host) ||
          !{'http', 'https'}.contains(endpoint.scheme)) {
        throw ArgumentError('Local mode requires a loopback endpoint');
      }
    } else if (endpoint.scheme != 'https') {
      throw ArgumentError('Remote mode requires HTTPS');
    }
  }
  final BackendMode mode;
  final Uri? url;
  final String? publicKey;
  String get label => switch (mode) {
    BackendMode.mock => 'Synthetic demo (not connected)',
    BackendMode.local => 'Local backend (connection not verified)',
    BackendMode.remote => 'Remote backend (connection not verified)',
  };
}

class AuthIdentity {
  const AuthIdentity(this.userId);
  final String userId;
}

abstract interface class AuthGateway {
  AuthIdentity? get currentIdentity;
  Stream<AuthIdentity?> get changes;
  Future<AuthIdentity?> signIn(String email, String password);
  Future<void> signOut();
  Future<void> requestPasswordReset(String email);
}

abstract interface class BackendGateway {
  Future<Object?> rpc(String function, Map<String, Object?> parameters);
  Future<List<Map<String, Object?>>> query(
    String table, {
    required Map<String, Object?> equals,
    required int offset,
    required int limit,
  });
}

class TransferLineInput {
  TransferLineInput(this.batchId, this.quantity) {
    if (batchId.trim().isEmpty || quantity <= 0 || quantity > 1000000) {
      throw ArgumentError('Invalid transfer item');
    }
  }
  final String batchId;
  final int quantity;
  Map<String, Object?> toJson() => {'batch_id': batchId, 'quantity': quantity};
}

class OrderLineInput {
  OrderLineInput(this.medicineId, this.quantity) {
    if (medicineId.trim().isEmpty || quantity < 1 || quantity > 100)
      throw ArgumentError('Invalid order item');
  }
  final String medicineId;
  final int quantity;
  Map<String, Object?> toJson() => {
    'medicine_id': medicineId,
    'quantity': quantity,
  };
}

/// No fallback to demo data; backend errors propagate to the caller.
class ConnectedRepository {
  ConnectedRepository(this.gateway);
  final BackendGateway gateway;
  static final _uuid = RegExp(
    r'^[a-fA-F0-9]{8}-(?:[a-fA-F0-9]{4}-){3}[a-fA-F0-9]{12}$',
  );
  static String _id(Object? value) {
    if (value is! String || !_uuid.hasMatch(value))
      throw FormatException('Expected UUID response');
    return value;
  }

  static void _key(String value) {
    if (!_uuid.hasMatch(value))
      throw ArgumentError('A UUID request key is required');
  }

  Future<String> createTransfer({
    required String organization,
    required String source,
    required String destination,
    required List<TransferLineInput> lines,
    required String requestKey,
  }) async {
    _key(requestKey);
    if (source == destination ||
        lines.isEmpty ||
        lines.length > 100 ||
        lines.map((l) => l.batchId).toSet().length != lines.length)
      throw ArgumentError('Invalid transfer');
    return _id(
      await gateway.rpc('create_transfer', {
        'p_org': organization,
        'p_source': source,
        'p_destination': destination,
        'p_items': lines.map((l) => l.toJson()).toList(),
        'p_key': requestKey,
      }),
    );
  }

  Future<String> approveTransfer(
    String organization,
    String transfer,
    String requestKey,
  ) => _transferAction('approve_transfer', organization, transfer, requestKey);
  Future<String> dispatchTransfer(
    String organization,
    String transfer,
    String requestKey,
  ) => _transferAction('dispatch_transfer', organization, transfer, requestKey);
  Future<String> _transferAction(
    String action,
    String organization,
    String transfer,
    String requestKey,
  ) async {
    _key(requestKey);
    return _id(
      await gateway.rpc(action, {
        'p_org': organization,
        'p_transfer': transfer,
        'p_key': requestKey,
      }),
    );
  }

  Future<String> receiveTransferItem(
    String organization,
    String transfer,
    String item,
    int quantity,
    String requestKey,
  ) async {
    _key(requestKey);
    if (quantity <= 0) throw ArgumentError('Invalid quantity');
    return _id(
      await gateway.rpc('receive_transfer_item', {
        'p_org': organization,
        'p_transfer': transfer,
        'p_item': item,
        'p_quantity': quantity,
        'p_key': requestKey,
      }),
    );
  }

  Future<String> createOrder({
    required String organization,
    required String branch,
    required String address,
    required List<OrderLineInput> lines,
    required String requestKey,
  }) async {
    _key(requestKey);
    if (lines.isEmpty ||
        lines.length > 30 ||
        lines.map((l) => l.medicineId).toSet().length != lines.length)
      throw ArgumentError('Invalid order');
    return _id(
      await gateway.rpc('create_order', {
        'p_org': organization,
        'p_branch': branch,
        'p_address': address,
        'p_items': lines.map((l) => l.toJson()).toList(),
        'p_key': requestKey,
      }),
    );
  }

  Future<String> cancelOrder(
    String organization,
    String order,
    String requestKey,
  ) async {
    _key(requestKey);
    return _id(
      await gateway.rpc('cancel_order', {
        'p_org': organization,
        'p_order': order,
        'p_key': requestKey,
      }),
    );
  }

  Future<List<Map<String, Object?>>> listBatches(
    String organization,
    String branch, {
    int offset = 0,
    int limit = 50,
  }) {
    if (offset < 0 || limit < 1 || limit > 100)
      throw ArgumentError('Invalid pagination');
    return gateway.query(
      'inventory_batches',
      equals: {'organization_id': organization, 'branch_id': branch},
      offset: offset,
      limit: limit,
    );
  }

  Future<List<Map<String, Object?>>> memberships(String userId) =>
      gateway.query(
        'memberships',
        equals: {'user_id': userId, 'active': true},
        offset: 0,
        limit: 100,
      );
}

/// Supabase equality matching requires non-null values. Refuse ambiguous
/// filters rather than removing a scope predicate or widening a query.
Map<String, Object> validatedEqualityFilters(Map<String, Object?> filters) {
  final result = <String, Object>{};
  for (final entry in filters.entries) {
    final value = entry.value;
    if (entry.key.trim().isEmpty || value == null) {
      throw ArgumentError('Equality filters must have non-null values');
    }
    result[entry.key] = value;
  }
  return Map.unmodifiable(result);
}
