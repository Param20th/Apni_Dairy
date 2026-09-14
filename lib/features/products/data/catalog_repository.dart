import 'package:apni_dairy/models/catalog_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CatalogRepository {
  CatalogRepository(this._client);

  final SupabaseClient _client;

  Future<List<ProductCategory>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select('id,name_hi,name_en')
        .eq('active', true)
        .order('sort_position')
        .order('name_hi');
    return rows.map(ProductCategory.fromJson).toList();
  }

  Future<List<CatalogProduct>> fetchProducts() async {
    final rows = await _client
        .from('products')
        .select(_productSelect)
        .eq('active', true)
        .order('sort_position')
        .order('name_hi');
    return rows.map(_mapProduct).toList();
  }

  Future<CatalogProduct> fetchProduct(String id) async {
    final row = await _client
        .from('products')
        .select(_productSelect)
        .eq('id', id)
        .eq('active', true)
        .single();
    return _mapProduct(row);
  }

  CatalogProduct _mapProduct(Map<String, dynamic> row) {
    final images = (row['product_images'] as List<dynamic>? ?? const [])
        .map((image) => Map<String, dynamic>.from(image as Map))
        .toList();
    for (final image in images) {
      final path = image['storage_path'] as String?;
      if (path != null) {
        image['public_url'] = _client.storage
            .from('product-images')
            .getPublicUrl(path);
      }
    }
    return CatalogProduct.fromJson({...row, 'product_images': images});
  }

  static const _productSelect = '''
    id,name_hi,name_en,category_id,short_description_hi,description_hi,
    short_description_en,description_en,
    freshness_info,image_url,
    product_images(storage_path,is_primary,sort_position),
    product_variants(id,unit,pack_size,mrp,selling_price,sort_position,active,is_default,
      inventory(quantity,availability)),
    product_sources(source_name,source_location,quality_check_message)
  ''';
}
