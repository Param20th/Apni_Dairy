import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/models/catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final product = CatalogProduct.fromJson({
    'id': 'product-1',
    'name_hi': 'दूध',
    'name_en': 'Milk',
    'category_id': 'category-1',
    'product_images': [
      {'public_url': 'https://example.com/milk.webp'},
    ],
    'product_variants': [
      {
        'id': 'variant-1',
        'unit': 'L',
        'pack_size': 1,
        'mrp': 70,
        'selling_price': 65,
        'inventory': [
          {'quantity': 4, 'availability': 'available'},
        ],
      },
    ],
    'product_sources': [],
  });

  test('catalog model maps variant stock and image', () {
    expect(product.nameHi, 'दूध');
    expect(product.imageUrl, 'https://example.com/milk.webp');
    expect(product.firstVariant?.sizeLabel, '1 L');
    expect(product.available, isTrue);
  });

  test('cart adds, decrements and removes a variant', () {
    final cart = CartController();
    final variant = product.firstVariant!;

    cart.add(product, variant);
    cart.add(product, variant);
    expect(cart.state[variant.id]?.quantity, 2);
    expect(cart.state[variant.id]?.total, 130);

    cart.decrement(variant.id);
    expect(cart.state[variant.id]?.quantity, 1);
    cart.decrement(variant.id);
    expect(cart.state, isEmpty);
  });
}
