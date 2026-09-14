import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class AdminOperationsRepository {
  AdminOperationsRepository(this.client);

  final SupabaseClient client;

  Future<Map<String, dynamic>?> business() async {
    final row = await client
        .from('dairies')
        .select('*')
        .order('created_at')
        .limit(1)
        .maybeSingle();
    return row == null ? null : Map<String, dynamic>.from(row);
  }

  Future<void> saveBusiness(Map<String, dynamic> values, {String? id}) async {
    if (id == null) {
      await client.from('dairies').insert(values);
    } else {
      await client
          .from('dairies')
          .update({
            ...values,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
    }
  }

  Future<List<Map<String, dynamic>>> products() async => _rows(
    await client
        .from('products')
        .select(
          '*,categories(name_hi,name_en),product_variants(*,inventory(*)),product_images(*)',
        )
        .order('sort_position')
        .limit(500),
  );

  Future<List<Map<String, dynamic>>> categories() async => _rows(
    await client
        .from('categories')
        .select('*')
        .order('sort_position')
        .limit(500),
  );

  Future<List<Map<String, dynamic>>> inventory() async => _rows(
    await client
        .from('inventory')
        .select(
          '*,product_variants(id,unit,pack_size,product_id,products(name_hi,name_en,category_id,product_images(storage_path,is_primary)))',
        )
        .order('quantity')
        .limit(1000),
  );

  Future<List<Map<String, dynamic>>> orders() async => _rows(
    await client
        .from('orders')
        .select(
          '*,customers(name,phone,email),addresses(house_number,street,locality,landmark,postal_code),order_items(*,products(name_hi,name_en))',
        )
        .order('created_at', ascending: false)
        .limit(1000),
  );

  Stream<List<Map<String, dynamic>>> orderChanges() => client
      .from('orders')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map(_rows);

  Future<List<Map<String, dynamic>>> schedules() async => _rows(
    await client
        .from('routines')
        .select(
          '*,customers(name,phone,email),addresses(house_number,street,locality,postal_code),products(name_hi,name_en),product_variants(unit,pack_size)',
        )
        .order('next_delivery_date')
        .limit(1000),
  );

  Future<List<Map<String, dynamic>>> customers() async => _rows(
    await client
        .from('customers')
        .select(
          '*,addresses(*),orders(id,total,status,created_at),routines(id,status),monthly_accounts(total,paid,status)',
        )
        .order('created_at', ascending: false)
        .limit(1000),
  );

  Future<List<Map<String, dynamic>>> offers() async => _rows(
    await client
        .from('offers')
        .select('*')
        .order('priority', ascending: false)
        .limit(500),
  );

  Future<List<Map<String, dynamic>>> contentBlocks() async => _rows(
    await client.from('content_blocks').select('*').order('key').limit(500),
  );

  Future<List<Map<String, dynamic>>> settings() async => _rows(
    await client.from('app_settings').select('*').order('key').limit(500),
  );

  Future<List<Map<String, dynamic>>> serviceAreas() async => _rows(
    await client.from('service_areas').select('*').order('name').limit(500),
  );

  Future<List<Map<String, dynamic>>> deliverySlots() async => _rows(
    await client
        .from('delivery_slots')
        .select('*')
        .order('sort_position')
        .limit(100),
  );

  Future<List<Map<String, dynamic>>> payments() async => _rows(
    await client
        .from('payments')
        .select('*,customers(name,phone,email),orders(id)')
        .order('created_at', ascending: false)
        .limit(1000),
  );

  Future<List<Map<String, dynamic>>> monthlyAccounts() async => _rows(
    await client
        .from('monthly_accounts')
        .select('*,customers(name,email,phone),monthly_account_entries(*)')
        .order('month', ascending: false)
        .limit(1000),
  );

  Future<void> activateMonthlyAccount(
    String customerId,
    DateTime month,
  ) => client.from('monthly_accounts').upsert({
    'customer_id': customerId,
    'month':
        '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-01',
    'total': 0,
    'paid': 0,
    'status': 'open',
  }, onConflict: 'customer_id,month');

  Future<void> recordMonthlyAdjustment({
    required String customerId,
    required DateTime month,
    required num amount,
    required String note,
  }) => client.rpc(
    'admin_record_monthly_adjustment',
    params: {
      'p_customer_id': customerId,
      'p_month':
          '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-01',
      'p_amount': amount,
      'p_note': note,
    },
  );

  Future<List<Map<String, dynamic>>> notifications() async => _rows(
    await client
        .from('notifications')
        .select('*,customers(name,phone,email)')
        .order('created_at', ascending: false)
        .limit(500),
  );

  Future<List<Map<String, dynamic>>> bulkEnquiries() async => _rows(
    await client
        .from('bulk_enquiries')
        .select('*,customers(name,email,phone)')
        .order('created_at', ascending: false)
        .limit(500),
  );

  Future<void> updateBulkEnquiry(String id, String status) => client.rpc(
    'admin_update_bulk_enquiry',
    params: {'p_enquiry_id': id, 'p_status': status},
  );

  Future<List<Map<String, dynamic>>> activity() async => _rows(
    await client
        .from('admin_activity_logs')
        .select('*')
        .order('created_at', ascending: false)
        .limit(1000),
  );

  Future<String?> defaultDairyId() async {
    final row = await client
        .from('dairies')
        .select('id')
        .order('created_at')
        .limit(1)
        .maybeSingle();
    return row?['id'] as String?;
  }

  Future<String> saveProduct(Map<String, dynamic> values, {String? id}) async {
    if (id == null) {
      final row = await client
          .from('products')
          .insert(values)
          .select('id')
          .single();
      return '${row['id']}';
    } else {
      await client
          .from('products')
          .update({
            ...values,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
      return id;
    }
  }

  Future<void> duplicateProduct(Map<String, dynamic> product) async {
    final dairyId = product['dairy_id'];
    final copiedProduct = await client
        .from('products')
        .insert({
          'dairy_id': dairyId,
          'name_hi': '${product['name_hi']} (कॉपी)',
          'name_en': '${product['name_en'] ?? product['name_hi']} Copy',
          'audio_text_hi': product['audio_text_hi'] ?? product['name_hi'],
          'category': product['category'] ?? 'dairy',
          'category_id': product['category_id'],
          'size': product['size'] ?? 1,
          'unit': product['unit'] ?? 'piece',
          'price': product['price'] ?? 0,
          'mrp': product['mrp'],
          'featured': false,
          'active': false,
          'tags': product['tags'] ?? <String>[],
          'supports_one_time': product['supports_one_time'] ?? true,
          'supports_schedule': product['supports_schedule'] ?? true,
          'min_order_quantity': product['min_order_quantity'] ?? 1,
          'max_order_quantity': product['max_order_quantity'],
          'max_daily_quantity': product['max_daily_quantity'],
        })
        .select('id')
        .single();

    final sourceVariants =
        (product['product_variants'] as List? ?? const [])
            .whereType<Map>()
            .map(Map<String, dynamic>.from)
            .where((variant) => variant['active'] != false)
            .toList()
          ..sort(
            (a, b) => (a['sort_position'] as num? ?? 0).compareTo(
              b['sort_position'] as num? ?? 0,
            ),
          );
    if (sourceVariants.isEmpty) {
      sourceVariants.add({
        'pack_size': product['size'] ?? 1,
        'unit': product['unit'] ?? 'piece',
        'selling_price': product['price'] ?? 0,
        'mrp': product['mrp'] ?? product['price'] ?? 0,
        'is_default': true,
      });
    }

    await replaceProductVariants('${copiedProduct['id']}', [
      for (var index = 0; index < sourceVariants.length; index++)
        {
          'quantity_value': sourceVariants[index]['pack_size'] ?? 1,
          'unit': sourceVariants[index]['unit'] ?? 'piece',
          'price': sourceVariants[index]['selling_price'] ?? 0,
          'mrp':
              sourceVariants[index]['mrp'] ??
              sourceVariants[index]['selling_price'] ??
              0,
          'stock': 0,
          'low_stock_threshold': 0,
          'is_default':
              sourceVariants[index]['is_default'] == true ||
              (!sourceVariants.any(
                    (variant) => variant['is_default'] == true,
                  ) &&
                  index == 0),
          'is_available': false,
          'is_active': true,
        },
    ]);
  }

  Future<void> archiveProduct(String id, bool archived) => client
      .from('products')
      .update({
        'active': !archived,
        'archived_at': archived
            ? DateTime.now().toUtc().toIso8601String()
            : null,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  Future<void> deleteProduct(String id) =>
      client.from('products').delete().eq('id', id);

  Future<String> saveVariant(
    Map<String, dynamic> values, {
    String? id,
    num initialStock = 0,
    num lowStockThreshold = 0,
  }) async {
    if (id == null) {
      final row = await client
          .from('product_variants')
          .insert(values)
          .select('id')
          .single();
      await client.from('inventory').insert({
        'variant_id': row['id'],
        'quantity': initialStock,
        'low_stock_threshold': lowStockThreshold,
        'availability': initialStock == 0
            ? 'unavailable'
            : initialStock <= lowStockThreshold
            ? 'low_stock'
            : 'available',
      });
      return '${row['id']}';
    } else {
      await client
          .from('product_variants')
          .update({
            ...values,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
      return id;
    }
  }

  Future<void> setInventory(String variantId, num quantity, num threshold) =>
      client.rpc(
        'admin_set_inventory',
        params: {
          'p_variant_id': variantId,
          'p_quantity': quantity,
          'p_low_stock_threshold': threshold,
        },
      );

  Future<void> replaceProductVariants(
    String productId,
    List<Map<String, dynamic>> variants,
  ) => client.rpc(
    'admin_replace_product_variants',
    params: {'p_product_id': productId, 'p_variants': variants},
  );

  Future<void> setProductAvailability(String productId, bool available) =>
      client.rpc(
        'admin_set_product_availability',
        params: {'p_product_id': productId, 'p_available': available},
      );

  Future<void> saveCategory(Map<String, dynamic> values, {String? id}) async {
    if (id == null) {
      await client.from('categories').insert(values);
    } else {
      await client
          .from('categories')
          .update({
            ...values,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
    }
  }

  Future<void> deleteCategory(String id) =>
      client.from('categories').delete().eq('id', id);

  Future<void> adjustInventory(
    String variantId,
    num change,
    String reason,
    String? note,
  ) => client.rpc(
    'admin_adjust_inventory',
    params: {
      'p_variant_id': variantId,
      'p_quantity_change': change,
      'p_reason': reason,
      'p_note': note,
    },
  );

  Future<void> updateOrder(
    String id, {
    String? status,
    String? paymentStatus,
    String? note,
    String? deliveryPerson,
    String? cancellationReason,
  }) => client.rpc(
    'admin_update_order',
    params: {
      'p_order_id': id,
      'p_status': status,
      'p_payment_status': paymentStatus,
      'p_admin_note': note,
      'p_delivery_person': deliveryPerson,
      'p_cancellation_reason': cancellationReason,
    },
  );

  Future<void> updateSchedule(String id, Map<String, dynamic> values) => client
      .from('routines')
      .update({
        ...values,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  Future<void> createSchedule(Map<String, dynamic> values) =>
      client.from('routines').insert(values);

  Future<void> addScheduleException(
    String routineId,
    DateTime date, {
    required bool skip,
    num? quantity,
    String? reason,
  }) => client.from('routine_overrides').upsert({
    'routine_id': routineId,
    'date':
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    'exception_type': skip ? 'skip' : 'quantity_override',
    'skip': skip,
    'new_quantity': quantity,
    'reason': reason,
  });

  Future<void> saveCustomer(String id, Map<String, dynamic> values) => client
      .from('customers')
      .update({
        ...values,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  Future<void> saveOffer(Map<String, dynamic> values, {String? id}) async {
    if (id == null) {
      await client.from('offers').insert(values);
    } else {
      await client
          .from('offers')
          .update({
            ...values,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
    }
  }

  Future<void> deleteOffer(String id) =>
      client.from('offers').delete().eq('id', id);

  Future<void> saveContent(Map<String, dynamic> values) =>
      client.from('content_blocks').upsert({
        ...values,
        'updated_by': client.auth.currentUser!.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

  Future<void> saveSetting(String key, Object value, {Object? previousValue}) =>
      client.from('app_settings').upsert({
        'key': key,
        'value': value,
        'previous_value': previousValue,
        'updated_by': client.auth.currentUser!.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

  Future<void> saveServiceArea(
    Map<String, dynamic> values, {
    String? id,
  }) async {
    if (id == null) {
      await client.from('service_areas').insert(values);
    } else {
      await client
          .from('service_areas')
          .update({
            ...values,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
    }
  }

  Future<void> saveDeliverySlot(
    Map<String, dynamic> values, {
    String? id,
  }) async {
    if (id == null) {
      await client.from('delivery_slots').insert(values);
    } else {
      await client
          .from('delivery_slots')
          .update({
            ...values,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
    }
  }

  Future<void> updatePayment(String id, Map<String, dynamic> values) => client
      .from('payments')
      .update({
        ...values,
        'recorded_by': client.auth.currentUser!.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  Future<void> createNotification(Map<String, dynamic> values) =>
      client.from('notifications').insert({...values, 'audience': 'global'});

  Future<String> uploadImage(
    String bucket,
    Uint8List bytes,
    String extension,
  ) async {
    if (bytes.length > 5 * 1024 * 1024) {
      throw const FormatException('Image must be 5 MB or smaller.');
    }
    final safeExtension = extension.toLowerCase();
    if (!const {'jpg', 'jpeg', 'png', 'webp', 'ico'}.contains(safeExtension)) {
      throw const FormatException('Use JPG, PNG, WebP or ICO.');
    }
    final path =
        '${client.auth.currentUser!.id}/${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    await client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: false),
        );
    return path;
  }

  Future<void> addProductImage(
    String productId,
    String storagePath, {
    bool primary = false,
  }) async {
    if (primary) {
      await client
          .from('product_images')
          .update({'is_primary': false})
          .eq('product_id', productId);
    }
    await client.from('product_images').insert({
      'product_id': productId,
      'storage_path': storagePath,
      'is_primary': primary,
    });
  }

  String publicUrl(String bucket, String path) =>
      client.storage.from(bucket).getPublicUrl(path);

  static List<Map<String, dynamic>> _rows(dynamic value) => (value as List)
      .map((row) => Map<String, dynamic>.from(row as Map))
      .toList();
}
