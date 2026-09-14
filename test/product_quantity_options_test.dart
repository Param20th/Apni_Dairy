import 'package:apni_dairy/core/widgets/product_card.dart';
import 'package:apni_dairy/features/admin/presentation/product_quantity_options_editor.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/models/catalog_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final product = CatalogProduct.fromJson({
    'id': 'milk',
    'name_hi': 'दूध',
    'name_en': 'Milk',
    'product_images': <Map<String, dynamic>>[],
    'product_sources': <Map<String, dynamic>>[],
    'product_variants': [
      {
        'id': '500ml',
        'unit': 'millilitre',
        'pack_size': 500,
        'mrp': 32,
        'selling_price': 32,
        'active': true,
        'is_default': false,
        'sort_position': 1,
        'inventory': {'quantity': 10, 'availability': 'available'},
      },
      {
        'id': '1l',
        'unit': 'millilitre',
        'pack_size': 1000,
        'mrp': 64,
        'selling_price': 64,
        'active': true,
        'is_default': true,
        'sort_position': 2,
        'inventory': {'quantity': 8, 'availability': 'available'},
      },
      {
        'id': 'removed',
        'unit': 'millilitre',
        'pack_size': 2000,
        'mrp': 120,
        'selling_price': 120,
        'active': false,
        'is_default': false,
        'sort_position': 3,
        'inventory': {'quantity': 4, 'availability': 'available'},
      },
    ],
  });

  test('catalog keeps active configured options and selects the default', () {
    expect(product.variants.map((variant) => variant.sizeLabel), [
      '500 ml',
      '1 L',
    ]);
    expect(product.firstVariant?.id, '1l');
    expect(product.variants.any((variant) => variant.id == 'removed'), isFalse);
  });

  test('pack count calculates physical quantity and current line price', () {
    final cart = CartController();
    final oneLitre = product.firstVariant!;
    cart.addQuantity(product, oneLitre, 3);

    expect(oneLitre.totalSizeLabel(3), '3 L');
    expect(cart.state[oneLitre.id]?.quantity, 3);
    expect(cart.state[oneLitre.id]?.total, 192);
  });

  test('admin validation prevents normalized duplicate quantities', () {
    final options = [
      ProductQuantityDraft(
        quantity: '1',
        unit: 'L',
        price: '64',
        mrp: '64',
        stock: '10',
        lowStockThreshold: '2',
        isDefault: true,
        isAvailable: true,
      ),
      ProductQuantityDraft(
        quantity: '1000',
        unit: 'ml',
        price: '64',
        mrp: '64',
        stock: '10',
        lowStockThreshold: '2',
        isDefault: false,
        isAvailable: true,
      ),
    ];

    expect(
      ProductQuantityOptionsEditor.validate(options),
      'Duplicate quantity options are not allowed.',
    );
    for (final option in options) {
      option.dispose();
    }
  });

  testWidgets('product card changes option and adds selected pack count', (
    tester,
  ) async {
    CatalogVariant? addedVariant;
    var addedPacks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 220,
              height: 470,
              child: ProductCard(
                name: 'Milk',
                variants: product.variants,
                onTap: () {},
                onAdd: (variant, packs) {
                  addedVariant = variant;
                  addedPacks = packs;
                },
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('500 ml'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('₹32 × 2 = ₹64'), findsOneWidget);
    await tester.tap(find.text('Add to cart'));

    expect(addedVariant?.id, '500ml');
    expect(addedPacks, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('out-of-stock option disables pack and cart controls', (
    tester,
  ) async {
    var added = false;
    const unavailable = CatalogVariant(
      id: 'sold-out',
      unit: 'millilitre',
      packSize: 500,
      price: 32,
      mrp: 32,
      available: false,
      isDefault: true,
      availability: 'temporarily_unavailable',
      stockQuantity: 10,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 220,
              height: 470,
              child: ProductCard(
                name: 'Milk',
                variants: const [unavailable],
                onTap: () {},
                onAdd: (_, _) => added = true,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Out of Stock'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    for (final button in tester.widgetList<IconButton>(
      find.byType(IconButton),
    )) {
      expect(button.onPressed, isNull);
    }
    await tester.tap(find.text('Add to cart'), warnIfMissed: false);
    expect(added, isFalse);
    expect(tester.takeException(), isNull);
  });
}
