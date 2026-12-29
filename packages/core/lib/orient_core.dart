class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.priceMinor,
    required this.stock,
    this.requiresPrescription = false,
  });

  final String id, name, category;
  final int priceMinor, stock;
  final bool requiresPrescription;
}

abstract interface class CatalogRepository {
  List<Product> products();
}

/// Fictional fixtures, never a verified medication catalogue.
class DemoCatalogRepository implements CatalogRepository {
  const DemoCatalogRepository();

  @override
  List<Product> products() => const [
    Product(
      id: 'P001',
      name: 'Daily Care Bandages',
      category: 'First aid',
      priceMinor: 24000,
      stock: 48,
    ),
    Product(
      id: 'P002',
      name: 'Gentle Hand Wash',
      category: 'Personal care',
      priceMinor: 39000,
      stock: 64,
    ),
    Product(
      id: 'P003',
      name: 'Digital Thermometer',
      category: 'Health devices',
      priceMinor: 125000,
      stock: 7,
    ),
    Product(
      id: 'P004',
      name: 'Care Cotton Pads',
      category: 'First aid',
      priceMinor: 18000,
      stock: 32,
    ),
    Product(
      id: 'P005',
      name: 'Sample Rx Item',
      category: 'Prescription',
      priceMinor: 52000,
      stock: 12,
      requiresPrescription: true,
    ),
    Product(
      id: 'P006',
      name: 'Soft Face Towels',
      category: 'Personal care',
      priceMinor: 32000,
      stock: 0,
    ),
  ];
}

String formatPkr(int amountMinor) {
  final whole = amountMinor ~/ 100;
  final fraction = (amountMinor % 100).toString().padLeft(2, '0');
  return 'PKR $whole.$fraction';
}

List<Product> searchCatalog(List<Product> products, String query) {
  final normalized = query.trim().toLowerCase();
  return products
      .where(
        (p) => '${p.name} ${p.category}'.toLowerCase().contains(normalized),
      )
      .toList(growable: false);
}
