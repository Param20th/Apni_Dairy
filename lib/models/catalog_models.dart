class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.nameHi,
    required this.nameEn,
  });

  final String id;
  final String nameHi;
  final String nameEn;

  factory ProductCategory.fromJson(Map<String, dynamic> json) =>
      ProductCategory(
        id: json['id'] as String,
        nameHi: json['name_hi'] as String,
        nameEn: json['name_en'] as String,
      );
}

class CatalogVariant {
  const CatalogVariant({
    required this.id,
    required this.unit,
    required this.packSize,
    required this.price,
    required this.mrp,
    required this.available,
  });

  final String id;
  final String unit;
  final num packSize;
  final num price;
  final num mrp;
  final bool available;

  String get sizeLabel => '${_number(packSize)} $unit';

  static String _number(num value) => value % 1 == 0
      ? value.toInt().toString()
      : value
            .toStringAsFixed(2)
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');

  factory CatalogVariant.fromJson(Map<String, dynamic> json) {
    final inventory = json['inventory'];
    final inventoryRow = inventory is List && inventory.isNotEmpty
        ? inventory.first as Map<String, dynamic>
        : inventory is Map<String, dynamic>
        ? inventory
        : null;
    return CatalogVariant(
      id: json['id'] as String,
      unit: json['unit'] as String,
      packSize: json['pack_size'] as num,
      price: json['selling_price'] as num,
      mrp: json['mrp'] as num,
      available:
          inventoryRow != null &&
          (inventoryRow['quantity'] as num? ?? 0) > 0 &&
          !const {
            'unavailable',
            'temporarily_unavailable',
          }.contains(inventoryRow['availability']),
    );
  }
}

class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.nameHi,
    required this.nameEn,
    required this.categoryId,
    required this.descriptionHi,
    required this.freshnessInfo,
    required this.imageUrl,
    required this.variants,
    required this.source,
  });

  final String id;
  final String nameHi;
  final String? nameEn;
  final String? categoryId;
  final String? descriptionHi;
  final String? freshnessInfo;
  final String? imageUrl;
  final List<CatalogVariant> variants;
  final ProductSource? source;

  CatalogVariant? get firstVariant => variants.isEmpty ? null : variants.first;
  bool get available => variants.any((variant) => variant.available);

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    final images = (json['product_images'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final variants = (json['product_variants'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(CatalogVariant.fromJson)
        .toList();
    final sourceJson = json['product_sources'];
    final sourceMap = sourceJson is List && sourceJson.isNotEmpty
        ? sourceJson.first as Map<String, dynamic>
        : sourceJson is Map<String, dynamic>
        ? sourceJson
        : null;
    return CatalogProduct(
      id: json['id'] as String,
      nameHi: json['name_hi'] as String,
      nameEn: json['name_en'] as String?,
      categoryId: json['category_id'] as String?,
      descriptionHi:
          json['description_hi'] as String? ??
          json['short_description_hi'] as String?,
      freshnessInfo: json['freshness_info'] as String?,
      imageUrl: images.isEmpty
          ? json['image_url'] as String?
          : images.first['public_url'] as String?,
      variants: variants,
      source: sourceMap == null ? null : ProductSource.fromJson(sourceMap),
    );
  }
}

class ProductSource {
  const ProductSource({required this.name, this.location, this.qualityMessage});

  final String name;
  final String? location;
  final String? qualityMessage;

  factory ProductSource.fromJson(Map<String, dynamic> json) => ProductSource(
    name: json['source_name'] as String,
    location: json['source_location'] as String?,
    qualityMessage: json['quality_check_message'] as String?,
  );
}
