import 'backend.dart';
import 'connected_read.dart';

String _identifier(String value) {
  if (!RegExp(r'^[a-fA-F0-9]{8}-(?:[a-fA-F0-9]{4}-){3}[a-fA-F0-9]{12}$')
      .hasMatch(value)) {
    throw ArgumentError('Invalid identifier');
  }
  return value;
}

/// Local cart preparation only. Server availability, price and clinical
/// eligibility are authoritative. No API call is made by this model.
class CheckoutDraft {
  CheckoutDraft({
    required String organizationId,
    required String branchId,
    required String customerId,
  }) : organizationId = _identifier(organizationId),
       branchId = _identifier(branchId),
       customerId = _identifier(customerId);
  final String organizationId, branchId, customerId;
  final Map<String, (RetailListing, int)> _items = {};

  int get count => _items.length;
  int get estimatedSubtotalMinor =>
      _items.values.fold(0, (sum, line) => sum + line.$1.priceMinor * line.$2);
  bool get requiresPrescription =>
      _items.values.any((line) => line.$1.requiresPrescription);

  void setQuantity(RetailListing item, int quantity) {
    if (item.organizationId != organizationId)
      throw ArgumentError('Cross-organization item');
    if (quantity < 0 || quantity > 100) throw ArgumentError('Invalid quantity');
    if (quantity == 0) {
      _items.remove(item.id);
      return;
    }
    if (!_items.containsKey(item.id) && count >= 30)
      throw StateError('Cart item limit reached');
    _items[item.id] = (item, quantity);
  }

  /// Immutable payload for retry with the same request key. This does not
  /// constitute an available quote or approval to submit to a live backend.
  CheckoutRequest prepare({
    required String addressId,
    required String requestKey,
  }) {
    if (_items.isEmpty) throw StateError('Cart is empty');
    return CheckoutRequest._(
      organizationId,
      branchId,
      customerId,
      _identifier(addressId),
      _identifier(requestKey),
      List.unmodifiable(
        _items.values.map((line) => OrderLineInput(line.$1.id, line.$2)),
      ),
      requiresPrescription,
    );
  }
}

class CheckoutRequest {
  const CheckoutRequest._(
    this.organizationId,
    this.branchId,
    this.customerId,
    this.addressId,
    this.requestKey,
    this.lines,
    this.requiresPrescriptionReview,
  );
  final String organizationId, branchId, customerId, addressId, requestKey;
  final List<OrderLineInput> lines;
  final bool requiresPrescriptionReview;

  /// Only the actual authenticated account may use the draft. This does not
  /// replace server authorization. Never include totals, identity or approval.
  Map<String, Object?> parametersFor(AuthIdentity identity) {
    if (identity.userId != customerId)
      throw StateError('Draft belongs to a different account');
    return Map.unmodifiable({
      'p_org': organizationId,
      'p_branch': branchId,
      'p_address': addressId,
      'p_items': List.unmodifiable(
        lines.map((line) => Map.unmodifiable(line.toJson())),
      ),
      'p_key': requestKey,
    });
  }
}
