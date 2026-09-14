import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/models/catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const availableVariant = CatalogVariant(
    id: 'variant-1',
    unit: 'pack',
    packSize: 1,
    price: 42,
    mrp: 45,
    available: true,
  );
  const unavailableVariant = CatalogVariant(
    id: 'variant-2',
    unit: 'pack',
    packSize: 1,
    price: 20,
    mrp: 20,
    available: false,
  );
  const product = CatalogProduct(
    id: 'product-1',
    nameHi: 'उत्पाद',
    nameEn: 'Product',
    categoryId: 'category',
    descriptionHi: null,
    descriptionEn: null,
    freshnessInfo: null,
    imageUrl: null,
    variants: [availableVariant, unavailableVariant],
    source: null,
  );

  test('reorder quantity is restored without placing an order', () {
    final cart = CartController();
    cart.addQuantity(product, availableVariant, 3);
    expect(cart.state[availableVariant.id]?.quantity, 3);
    expect(cart.state[availableVariant.id]?.total, 126);
  });

  test('unavailable reorder item is not added', () {
    final cart = CartController();
    cart.addQuantity(product, unavailableVariant, 2);
    expect(cart.state, isEmpty);
  });
}
