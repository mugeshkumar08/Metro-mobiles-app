import 'product_catalog.dart';

/// Demo inventory — replace with API/admin dashboard fetch.
class DemoProductCatalog implements ProductCatalogSource {
  DemoProductCatalog();

  static final List<ProductCategory> _categories = [
    const ProductCategory(id: 'phones', name: 'Smartphones'),
    const ProductCategory(id: 'feature', name: 'Feature phones'),
    const ProductCategory(id: 'cases', name: 'Cases & covers'),
    const ProductCategory(id: 'charge', name: 'Chargers & cables'),
    const ProductCategory(id: 'audio', name: 'Audio'),
    const ProductCategory(id: 'guards', name: 'Screen guards'),
    const ProductCategory(id: 'power', name: 'Power banks'),
    const ProductCategory(id: 'wear', name: 'Smartwatches'),
    const ProductCategory(id: 'other', name: 'Other / manual'),
  ];

  static final List<ProductBrand> _brands = [
    const ProductBrand(id: 'samsung', name: 'Samsung'),
    const ProductBrand(id: 'xiaomi', name: 'Xiaomi / Redmi'),
    const ProductBrand(id: 'apple', name: 'Apple'),
    const ProductBrand(id: 'vivo', name: 'vivo'),
    const ProductBrand(id: 'oppo', name: 'OPPO'),
    const ProductBrand(id: 'realme', name: 'realme'),
    const ProductBrand(id: 'oneplus', name: 'OnePlus'),
    const ProductBrand(id: 'nokia', name: 'Nokia'),
    const ProductBrand(id: 'jio', name: 'Jio'),
    const ProductBrand(id: 'other', name: 'Other'),
  ];

  static final List<CatalogProduct> _products = [
    // Smartphones — Samsung
    CatalogProduct(
      id: 'p1',
      categoryId: 'phones',
      brandId: 'samsung',
      name: 'Galaxy A35 (128GB)',
      unitPrice: 18999,
      colors: ['Black', 'Blue', 'Silver'],
    ),
    CatalogProduct(
      id: 'p2',
      categoryId: 'phones',
      brandId: 'samsung',
      name: 'Galaxy A55 (128GB)',
      unitPrice: 26999,
      colors: ['Black', 'Blue', 'Lilac'],
    ),
    // Smartphones — Xiaomi
    CatalogProduct(
      id: 'p3',
      categoryId: 'phones',
      brandId: 'xiaomi',
      name: 'Redmi Note 13 Pro (256GB)',
      unitPrice: 24999,
      colors: ['Black', 'White', 'Green'],
    ),
    // Smartphones — Apple
    CatalogProduct(
      id: 'p4',
      categoryId: 'phones',
      brandId: 'apple',
      name: 'iPhone 15 (128GB)',
      unitPrice: 65900,
      colors: ['Black', 'Blue', 'Pink', 'Yellow', 'Green'],
    ),
    // Smartphones — vivo
    CatalogProduct(
      id: 'p5',
      categoryId: 'phones',
      brandId: 'vivo',
      name: 'vivo T3 5G (128GB)',
      unitPrice: 19999,
      colors: ['Black', 'Blue'],
    ),
    // Feature phones — Nokia
    CatalogProduct(
      id: 'f1',
      categoryId: 'feature',
      brandId: 'nokia',
      name: 'Nokia 105 (2023)',
      unitPrice: 1299,
      colors: ['Black', 'Blue'],
    ),
    // Feature phones — Jio
    CatalogProduct(
      id: 'f2',
      categoryId: 'feature',
      brandId: 'jio',
      name: 'Jio Bharat V2',
      unitPrice: 999,
      colors: ['Black', 'Blue'],
    ),
    // Cases
    CatalogProduct(
      id: 'c1',
      categoryId: 'cases',
      brandId: 'other',
      name: 'Silicone case — universal 6.5"',
      unitPrice: 299,
    ),
    CatalogProduct(
      id: 'c2',
      categoryId: 'cases',
      brandId: 'samsung',
      name: 'Leather flip cover — Samsung A series',
      unitPrice: 599,
    ),
    CatalogProduct(
      id: 'c3',
      categoryId: 'cases',
      brandId: 'apple',
      name: 'Rugged armor case — iPhone 15',
      unitPrice: 799,
    ),
    // Chargers
    CatalogProduct(
      id: 'ch1',
      categoryId: 'charge',
      brandId: 'samsung',
      name: '25W USB-C adapter',
      unitPrice: 799,
    ),
    CatalogProduct(
      id: 'ch2',
      categoryId: 'charge',
      brandId: 'other',
      name: 'Type-C cable 1.2m',
      unitPrice: 249,
    ),
    CatalogProduct(
      id: 'ch3',
      categoryId: 'charge',
      brandId: 'other',
      name: 'Car charger dual USB',
      unitPrice: 449,
    ),
    // Audio
    CatalogProduct(
      id: 'a1',
      categoryId: 'audio',
      brandId: 'other',
      name: 'TWS earbuds — basic',
      unitPrice: 1299,
    ),
    CatalogProduct(
      id: 'a2',
      categoryId: 'audio',
      brandId: 'other',
      name: 'TWS ANC',
      unitPrice: 2999,
    ),
    CatalogProduct(
      id: 'a3',
      categoryId: 'audio',
      brandId: 'other',
      name: 'Wired earphones 3.5mm',
      unitPrice: 399,
    ),
    // Guards
    CatalogProduct(
      id: 'g1',
      categoryId: 'guards',
      brandId: 'other',
      name: 'Tempered glass — universal',
      unitPrice: 199,
    ),
    CatalogProduct(
      id: 'g2',
      categoryId: 'guards',
      brandId: 'apple',
      name: 'Privacy tempered — iPhone 15',
      unitPrice: 499,
    ),
    // Power
    CatalogProduct(
      id: 'pw1',
      categoryId: 'power',
      brandId: 'other',
      name: '10000mAh power bank',
      unitPrice: 899,
    ),
    CatalogProduct(
      id: 'pw2',
      categoryId: 'power',
      brandId: 'other',
      name: '20000mAh power bank',
      unitPrice: 1499,
    ),
    // Wear
    CatalogProduct(
      id: 'w1',
      categoryId: 'wear',
      brandId: 'other',
      name: 'Smart band',
      unitPrice: 1999,
    ),
    CatalogProduct(
      id: 'w2',
      categoryId: 'wear',
      brandId: 'other',
      name: 'Smartwatch — round',
      unitPrice: 3999,
    ),
    // Manual
    CatalogProduct(
      id: 'o1',
      categoryId: 'other',
      brandId: 'other',
      name: 'Custom item (edit name & price)',
      unitPrice: 0,
    ),
  ];

  @override
  List<ProductCategory> get categories => List.unmodifiable(_categories);

  @override
  List<ProductBrand> get brands => List.unmodifiable(_brands);

  @override
  List<ProductBrand> brandsForCategory(String categoryId) {
    final ids = _products
        .where((p) => p.categoryId == categoryId && p.brandId != null)
        .map((p) => p.brandId!)
        .toSet();
    return _brands.where((b) => ids.contains(b.id)).toList();
  }

  @override
  List<CatalogProduct> productsForCategory(
    String categoryId, {
    String? brandId,
  }) {
    return _products
        .where(
          (e) =>
              e.categoryId == categoryId &&
              (brandId == null || e.brandId == brandId),
        )
        .toList();
  }
}
