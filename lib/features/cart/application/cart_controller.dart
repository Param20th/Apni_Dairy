import 'package:apni_dairy/models/catalog_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CartItem {
  const CartItem({
    required this.product,
    required this.variant,
    required this.quantity,
  });

  final CatalogProduct product;
  final CatalogVariant variant;
  final int quantity;
  num get total => variant.price * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
    product: product,
    variant: variant,
    quantity: quantity ?? this.quantity,
  );
}

class CartController extends StateNotifier<Map<String, CartItem>> {
  CartController() : super(const {});

  void add(CatalogProduct product, CatalogVariant variant) {
    addQuantity(product, variant, 1);
  }

  void addQuantity(
    CatalogProduct product,
    CatalogVariant variant,
    int quantity,
  ) {
    if (!variant.available) return;
    if (quantity <= 0) return;
    final current = state[variant.id];
    state = {
      ...state,
      variant.id: current == null
          ? CartItem(product: product, variant: variant, quantity: quantity)
          : current.copyWith(quantity: current.quantity + quantity),
    };
  }

  void decrement(String variantId) {
    final current = state[variantId];
    if (current == null) return;
    if (current.quantity == 1) {
      remove(variantId);
      return;
    }
    state = {
      ...state,
      variantId: current.copyWith(quantity: current.quantity - 1),
    };
  }

  void remove(String variantId) {
    state = Map.of(state)..remove(variantId);
  }

  void clear() => state = const {};
}

final cartProvider =
    StateNotifierProvider<CartController, Map<String, CartItem>>(
      (ref) => CartController(),
    );

final cartCountProvider = Provider<int>((ref) {
  return ref
      .watch(cartProvider)
      .values
      .fold(0, (sum, item) => sum + item.quantity);
});

final cartTotalProvider = Provider<num>((ref) {
  return ref
      .watch(cartProvider)
      .values
      .fold<num>(0, (sum, item) => sum + item.total);
});
