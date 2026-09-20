import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/models/catalog_models.dart';

class ReorderResult {
  const ReorderResult({required this.items, required this.unavailableItems});
  final List<CartItem> items;
  final List<String> unavailableItems;
  int get unavailable => unavailableItems.length;
  int get addedCount => items.fold(0, (total, item) => total + item.quantity);
}

class OrdersRepository {
  const OrdersRepository(this.client);

  final SupabaseClient client;

  Stream<List<Map<String, dynamic>>> watchCustomerOrders() {
    final customerId = client.auth.currentUser?.id;
    if (customerId == null) {
      return Stream.value(const <Map<String, dynamic>>[]);
    }
    return client
        .from('orders')
        .stream(primaryKey: const ['id'])
        .eq('customer_id', customerId)
        .order('created_at', ascending: false);
  }

  Stream<Map<String, dynamic>> watchOrderDetail(String orderId) {
    final customerId = client.auth.currentUser?.id;
    if (customerId == null) {
      return Stream.error(StateError('Authentication required.'));
    }
    final orderChanges = client
        .from('orders')
        .stream(primaryKey: const ['id'])
        .eq('id', orderId)
        .eq('customer_id', customerId)
        .map<void>((rows) {
          if (rows.isEmpty) throw StateError('Order not found.');
        });
    final historyChanges = client
        .from('order_status_history')
        .stream(primaryKey: const ['id'])
        .eq('order_id', orderId)
        .map<void>((_) {});

    late final StreamController<void> changes;
    StreamSubscription<void>? orderSubscription;
    StreamSubscription<void>? historySubscription;
    changes = StreamController<void>(
      onListen: () {
        orderSubscription = orderChanges.listen(
          changes.add,
          onError: changes.addError,
        );
        historySubscription = historyChanges.listen(
          changes.add,
          onError: changes.addError,
        );
      },
      onCancel: () async {
        await orderSubscription?.cancel();
        await historySubscription?.cancel();
      },
    );

    return changes.stream.asyncMap((_) async {
      final row = await client
          .from('orders')
          .select(
            '*,addresses(*),order_items(*,products(name_hi,name_en,image_url)),order_status_history(*)',
          )
          .eq('id', orderId)
          .eq('customer_id', customerId)
          .single();
      return Map<String, dynamic>.from(row);
    });
  }

  Future<ReorderResult> buildReorder(String orderId) async {
    final customerId = client.auth.currentUser?.id;
    if (customerId == null) throw StateError('Authentication required.');
    final order = await client
        .from('orders')
        .select('id')
        .eq('id', orderId)
        .eq('customer_id', customerId)
        .maybeSingle();
    if (order == null) throw StateError('Order not found.');
    final rows = await client
        .from('order_items')
        .select(
          'quantity,products(id,name_hi,name_en,category_id,description_hi,description_en,image_url,active,supports_one_time,min_order_quantity,max_order_quantity),product_variants(id,unit,pack_size,mrp,selling_price,active,inventory(quantity,availability))',
        )
        .eq('order_id', orderId);
    final items = <CartItem>[];
    final unavailableItems = <String>[];
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw);
      final productRow = row['products'] is Map
          ? Map<String, dynamic>.from(row['products'] as Map)
          : null;
      final variantRow = row['product_variants'] is Map
          ? Map<String, dynamic>.from(row['product_variants'] as Map)
          : null;
      final itemName =
          productRow?['name_en']?.toString().trim().isNotEmpty == true
          ? '${productRow!['name_en']}'
          : '${productRow?['name_hi'] ?? 'Product'}';
      if (productRow == null ||
          variantRow == null ||
          productRow['active'] != true ||
          productRow['supports_one_time'] != true ||
          variantRow['active'] != true) {
        unavailableItems.add(itemName);
        continue;
      }
      final variant = CatalogVariant.fromJson(variantRow);
      if (!variant.available) {
        unavailableItems.add(itemName);
        continue;
      }
      final requested = (row['quantity'] as num? ?? 0).round();
      final inventory = variantRow['inventory'];
      final inventoryRow = inventory is Map
          ? inventory
          : inventory is List && inventory.isNotEmpty
          ? inventory.first as Map
          : null;
      final stock = (inventoryRow?['quantity'] as num? ?? 0).floor();
      final maxOrder = (productRow['max_order_quantity'] as num?)?.floor();
      final minOrder = (productRow['min_order_quantity'] as num?)?.ceil() ?? 1;
      final allowed = maxOrder == null
          ? stock
          : (stock < maxOrder ? stock : maxOrder);
      final quantity = requested.clamp(0, allowed).toInt();
      if (quantity < minOrder) {
        unavailableItems.add(itemName);
        continue;
      }
      final product = CatalogProduct(
        id: '${productRow['id']}',
        nameHi: '${productRow['name_hi']}',
        nameEn: productRow['name_en'] as String?,
        categoryId: productRow['category_id'] as String?,
        descriptionHi: productRow['description_hi'] as String?,
        descriptionEn: productRow['description_en'] as String?,
        freshnessInfo: null,
        imageUrl: productRow['image_url'] as String?,
        variants: [variant],
        source: null,
      );
      items.add(
        CartItem(product: product, variant: variant, quantity: quantity),
      );
      if (quantity < requested) unavailableItems.add(itemName);
    }
    return ReorderResult(items: items, unavailableItems: unavailableItems);
  }

  Future<void> cancelOrder(String orderId) async {
    await client.rpc(
      'cancel_customer_order',
      params: {'p_order_id': orderId, 'p_reason': 'Cancelled by customer'},
    );
  }
}
