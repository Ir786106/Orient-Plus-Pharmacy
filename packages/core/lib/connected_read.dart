import 'backend.dart';

// These DTOs parse server records, never fabricate missing values or grant access.
String _text(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Invalid $key');
  }
  return value;
}

String _uuid(String value) {
  if (!RegExp(r'^[a-fA-F0-9]{8}-(?:[a-fA-F0-9]{4}-){3}[a-fA-F0-9]{12}$')
      .hasMatch(value)) {
    throw FormatException('Invalid identifier');
  }
  return value;
}

String _id(Map<String, Object?> row, String key) => _uuid(_text(row, key));

int _integer(
  Map<String, Object?> row,
  String key, {
  int max = 9007199254740991,
}) {
  final value = row[key];
  if (value is! int || value < 0 || value > max) {
    throw FormatException('Invalid $key');
  }
  return value;
}

bool _flag(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is! bool) throw FormatException('Invalid $key');
  return value;
}

class RetailListing {
  RetailListing.fromRow(Map<String, Object?> row)
    : id = _id(row, 'id'),
      organizationId = _id(row, 'organization_id'),
      name = _text(row, 'name'),
      sku = _text(row, 'sku'),
      priceMinor = _integer(row, 'price_minor', max: 1000000000),
      requiresPrescription = _flag(row, 'requires_prescription') {
    if (!_flag(row, 'active') || !_flag(row, 'retail_enabled')) {
      throw const FormatException('Non-retail listing returned');
    }
  }
  final String id, organizationId, name, sku;
  final int priceMinor;
  final bool requiresPrescription;
}

enum BatchState { available, quarantined, recalled }

class BranchBatch {
  BranchBatch.fromRow(Map<String, Object?> row)
    : id = _id(row, 'id'),
      organizationId = _id(row, 'organization_id'),
      branchId = _id(row, 'branch_id'),
      medicineId = _id(row, 'medicine_id'),
      lot = _text(row, 'lot'),
      expiry = _text(row, 'expiry'),
      quantity = _integer(row, 'quantity', max: 1000000000),
      reserved = _integer(row, 'reserved', max: 1000000000),
      state = BatchState.values.byName(_text(row, 'status')) {
    final parsed = DateTime.tryParse(expiry);
    if (parsed == null ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(expiry) ||
        parsed.toIso8601String().substring(0, 10) != expiry ||
        reserved > quantity) {
      throw const FormatException('Invalid batch balance or expiry');
    }
  }
  final String id, organizationId, branchId, medicineId, lot, expiry;
  final int quantity, reserved;
  final BatchState state;
  // Physical unreserved stock only. Not a guarantee of sale eligibility.
  int get unreserved => quantity - reserved;
}

enum CustomerOrderState { pendingVerification, confirmed, cancelled }

class CustomerOrderSummary {
  CustomerOrderSummary.fromRow(Map<String, Object?> row)
    : id = _id(row, 'id'),
      organizationId = _id(row, 'organization_id'),
      branchId = _id(row, 'branch_id'),
      customerId = _id(row, 'customer_id'),
      totalMinor = _integer(row, 'total_minor'),
      requiresPrescription = _flag(row, 'requires_prescription'),
      createdAt = DateTime.parse(_text(row, 'created_at')),
      state = switch (_text(row, 'status')) {
        'pending_verification' => CustomerOrderState.pendingVerification,
        'confirmed' => CustomerOrderState.confirmed,
        'cancelled' => CustomerOrderState.cancelled,
        _ => throw const FormatException('Unknown order state'),
      } {
    if (_text(row, 'payment_method') != 'cod' ||
        (requiresPrescription && state == CustomerOrderState.confirmed)) {
      throw const FormatException('Unsupported or unsafe order state');
    }
  }
  final String id, organizationId, branchId, customerId;
  final int totalMinor;
  final bool requiresPrescription;
  final DateTime createdAt;
  final CustomerOrderState state;
}

/// Read-only integration; PostgreSQL RLS is authoritative. Filters are an
/// additional client-side guard, not permission checks or a substitute for RLS.
class ConnectedReadRepository {
  ConnectedReadRepository(this.gateway);
  final BackendGateway gateway;

  Future<List<RetailListing>> retailCatalog({
    int offset = 0,
    int limit = 50,
  }) async {
    final rows = await _query(
      'medicines',
      {'active': true, 'retail_enabled': true},
      offset,
      limit,
    );
    return List.unmodifiable(rows.map(RetailListing.fromRow));
  }

  Future<List<BranchBatch>> inventory(
    String organizationId,
    String branchId, {
    int offset = 0,
    int limit = 50,
  }) async {
    final rows = await _query(
      'inventory_batches',
      {'organization_id': _uuid(organizationId), 'branch_id': _uuid(branchId)},
      offset,
      limit,
    );
    final result = rows.map(BranchBatch.fromRow).toList();
    if (result.any(
      (r) => r.organizationId != organizationId || r.branchId != branchId,
    )) {
      throw const FormatException('Unexpected inventory scope');
    }
    return List.unmodifiable(result);
  }

  Future<List<CustomerOrderSummary>> customerOrders(
    String userId, {
    int offset = 0,
    int limit = 50,
  }) async {
    final rows = await _query(
      'orders',
      {'customer_id': _uuid(userId)},
      offset,
      limit,
    );
    final result = rows.map(CustomerOrderSummary.fromRow).toList();
    if (result.any((r) => r.customerId != userId)) {
      throw const FormatException('Unexpected customer scope');
    }
    return List.unmodifiable(result);
  }

  Future<List<Map<String, Object?>>> _query(
    String table,
    Map<String, Object?> filters,
    int offset,
    int limit,
  ) {
    if (offset < 0 || limit < 1 || limit > 100)
      throw ArgumentError('Invalid pagination');
    return gateway.query(table, equals: filters, offset: offset, limit: limit);
  }
}
