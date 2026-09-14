String formatPhysicalQuantity(num quantity, String unit) {
  final normalized = unit.toLowerCase();
  if (const {'millilitre', 'milliliter', 'ml'}.contains(normalized)) {
    return quantity >= 1000 && quantity % 1000 == 0
        ? '${_catalogNumber(quantity / 1000)} L'
        : '${_catalogNumber(quantity)} ml';
  }
  if (const {'litre', 'liter', 'l'}.contains(normalized)) {
    return '${_catalogNumber(quantity)} L';
  }
  if (const {'gram', 'g'}.contains(normalized)) {
    return quantity >= 1000 && quantity % 1000 == 0
        ? '${_catalogNumber(quantity / 1000)} kg'
        : '${_catalogNumber(quantity)} g';
  }
  if (const {'kilogram', 'kg'}.contains(normalized)) {
    return '${_catalogNumber(quantity)} kg';
  }
  return '${_catalogNumber(quantity)} ${normalized == 'piece' && quantity != 1 ? 'pieces' : unit}';
}

String _catalogNumber(num value) => value % 1 == 0
    ? value.toInt().toString()
    : value
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');

class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.nameHi,
    required this.nameEn,
  });

  final String id;
  final String nameHi;
  final String nameEn;

  String nameFor(String languageCode) => languageCode == 'en' ? nameEn : nameHi;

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
    this.isDefault = false,
    this.stockQuantity = 0,
    this.availability = 'unavailable',
    this.sortPosition = 0,
  });

  final String id;
  final String unit;
  final num packSize;
  final num price;
  final num mrp;
  final bool available;
  final bool isDefault;
  final num stockQuantity;
  final String availability;
  final int sortPosition;

  String get sizeLabel => formatPhysicalQuantity(packSize, unit);

  String totalSizeLabel(int packCount) =>
      formatPhysicalQuantity(packSize * packCount, unit);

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
      isDefault: json['is_default'] == true,
      stockQuantity: inventoryRow?['quantity'] as num? ?? 0,
      availability: '${inventoryRow?['availability'] ?? 'unavailable'}',
      sortPosition: (json['sort_position'] as num? ?? 0).round(),
      available:
          json['active'] != false &&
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
    required this.descriptionEn,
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
  final String? descriptionEn;
  final String? freshnessInfo;
  final String? imageUrl;
  final List<CatalogVariant> variants;
  final ProductSource? source;

  CatalogVariant? get firstVariant => variants.isEmpty
      ? null
      : variants.firstWhere(
          (variant) => variant.isDefault,
          orElse: () => variants.first,
        );
  bool get available => variants.any((variant) => variant.available);
  String nameFor(String languageCode) => languageCode == 'en'
      ? (nameEn?.trim().isNotEmpty == true ? nameEn! : '')
      : nameHi;
  String? descriptionFor(String languageCode) =>
      languageCode == 'en' ? descriptionEn : descriptionHi;

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    final images = (json['product_images'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    Map<String, dynamic>? displayImage;
    for (final image in images) {
      if (image['is_primary'] == true) {
        displayImage = image;
        break;
      }
    }
    if (displayImage == null && images.isNotEmpty) displayImage = images.first;
    final variants =
        (json['product_variants'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .where((variant) => variant['active'] != false)
            .map(CatalogVariant.fromJson)
            .toList()
          ..sort((a, b) {
            final byPosition = a.sortPosition.compareTo(b.sortPosition);
            return byPosition != 0
                ? byPosition
                : a.packSize.compareTo(b.packSize);
          });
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
      descriptionEn:
          json['description_en'] as String? ??
          json['short_description_en'] as String?,
      freshnessInfo: json['freshness_info'] as String?,
      imageUrl:
          displayImage?['public_url'] as String? ??
          json['image_url'] as String?,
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
