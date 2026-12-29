import '../packages/core/lib/orient_core.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final products = const DemoCatalogRepository().products();
  check(products.length == 6, 'fixture count');
  check(
    products.map((p) => p.id).toSet().length == products.length,
    'unique IDs',
  );
  check(
    searchCatalog(products, 'THERMOMETER').single.id == 'P003',
    'case-insensitive search',
  );
  check(searchCatalog(products, 'missing').isEmpty, 'empty results');
  check(formatPkr(125000) == 'PKR 1250.00', 'minor units');
  check(
    products.every((p) => p.stock >= 0 && p.priceMinor >= 0),
    'nonnegative fixture values',
  );
  check(
    products.where((p) => p.requiresPrescription).length == 1,
    'prescription flag',
  );
  print('PASS: 7 core smoke checks');
}
