// Types for inventory sold under Mobile & accessories.
// Swap DemoProductCatalog for a remote/admin-backed implementation later.

class ProductCategory {
  const ProductCategory({required this.id, required this.name});

  final String id;
  final String name;
}

class ProductBrand {
  const ProductBrand({required this.id, required this.name});

  final String id;
  final String name;
}

class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.unitPrice,
    this.brandId,
    this.colors = const [],
    this.phoneCondition = 'new',
  });

  final String id;
  final String categoryId;
  final String name;
  final String? brandId;

  /// Suggested retail unit price (₹). Editable at sale time.
  final double unitPrice;

  /// Available color variants (empty = color N/A).
  final List<String> colors;

  /// 'new' or 'second_hand'.
  final String phoneCondition;
}

/// Contract for future: `AdminProductCatalog implements ProductCatalogSource`.
abstract class ProductCatalogSource {
  List<ProductCategory> get categories;
  List<ProductBrand> get brands;
  List<ProductBrand> brandsForCategory(String categoryId);
  List<CatalogProduct> productsForCategory(String categoryId, {String? brandId});
}
