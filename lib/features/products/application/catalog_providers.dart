import 'dart:async';

import 'package:apni_dairy/features/products/data/catalog_repository.dart';
import 'package:apni_dairy/models/catalog_models.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final catalogRepositoryProvider = Provider<CatalogRepository?>((ref) {
  final client = ref.watch(supabaseBootstrapProvider).client;
  return client == null ? null : CatalogRepository(client);
});

final categoriesProvider = FutureProvider.autoDispose<List<ProductCategory>>((
  ref,
) {
  final keepAlive = ref.keepAlive();
  final expiry = Timer(const Duration(minutes: 10), keepAlive.close);
  ref.onDispose(expiry.cancel);
  return ref.watch(catalogRepositoryProvider)!.fetchCategories();
});

final productsProvider = FutureProvider.autoDispose<List<CatalogProduct>>((
  ref,
) {
  final keepAlive = ref.keepAlive();
  final expiry = Timer(const Duration(seconds: 45), keepAlive.close);
  ref.onDispose(expiry.cancel);
  return ref.watch(catalogRepositoryProvider)!.fetchProducts();
});

final productProvider = FutureProvider.autoDispose
    .family<CatalogProduct, String>((ref, id) {
      return ref.watch(catalogRepositoryProvider)!.fetchProduct(id);
    });
