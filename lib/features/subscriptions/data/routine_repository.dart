import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerRoutine {
  const CustomerRoutine({
    required this.id,
    required this.productName,
    required this.productNameEn,
    required this.quantity,
    required this.morningQuantity,
    required this.eveningQuantity,
    required this.activeDays,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.productId,
    required this.variantId,
    required this.addressId,
    required this.deliveryWindow,
    required this.nextDeliveryDate,
  });

  final String id;
  final String productName;
  final String? productNameEn;
  final num quantity;
  final num morningQuantity;
  final num eveningQuantity;
  final List<int> activeDays;
  final String status;
  final DateTime startDate;
  final DateTime? endDate;
  final String productId;
  final String? variantId;
  final String? addressId;
  final String deliveryWindow;
  final DateTime? nextDeliveryDate;

  String productNameFor(String languageCode) => languageCode == 'en'
      ? (productNameEn?.trim().isNotEmpty == true
            ? productNameEn!
            : productName)
      : productName;

  factory CustomerRoutine.fromJson(Map<String, dynamic> json) {
    final product = json['products'];
    final productRow = product is List && product.isNotEmpty
        ? product.first as Map<String, dynamic>
        : product as Map<String, dynamic>?;
    return CustomerRoutine(
      id: json['id'] as String,
      productName: productRow?['name_hi'] as String? ?? 'उत्पाद',
      productNameEn: productRow?['name_en'] as String?,
      quantity: json['quantity'] as num,
      morningQuantity: json['morning_quantity'] as num,
      eveningQuantity: json['evening_quantity'] as num,
      activeDays: (json['active_days'] as List<dynamic>).cast<int>(),
      status: json['status'] as String,
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: json['end_date'] == null
          ? null
          : DateTime.tryParse('${json['end_date']}'),
      productId: '${json['product_id']}',
      variantId: json['variant_id'] as String?,
      addressId: json['address_id'] as String?,
      deliveryWindow: '${json['time_slot_start']}'.compareTo('12:00') < 0
          ? 'morning'
          : 'evening',
      nextDeliveryDate: json['next_delivery_date'] == null
          ? null
          : DateTime.tryParse('${json['next_delivery_date']}'),
    );
  }
}

class RoutineRepository {
  RoutineRepository(this._client);

  final SupabaseClient _client;

  Future<List<CustomerRoutine>> fetchMine() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    final rows = await _client
        .from('routines')
        .select(
          'id,product_id,quantity,morning_quantity,evening_quantity,active_days,status,start_date,end_date,next_delivery_date,variant_id,address_id,time_slot_start,products(name_hi,name_en)',
        )
        .eq('customer_id', userId)
        .neq('status', 'cancelled')
        .order('created_at', ascending: false);
    return rows.map(CustomerRoutine.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> routineProducts() async {
    final rows = await _client
        .from('products')
        .select(
          'id,name_hi,name_en,product_variants(id,unit,pack_size,selling_price,inventory(quantity,availability))',
        )
        .eq('active', true)
        .eq('supports_schedule', true)
        .order('name_hi');
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<List<Map<String, dynamic>>> addresses() async {
    final rows = await _client
        .from('addresses')
        .select('*')
        .order('is_default', ascending: false);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<List<Map<String, dynamic>>> slots() async {
    final rows = await _client
        .from('delivery_slots')
        .select('*')
        .eq('active', true)
        .order('sort_position');
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> create({
    required String productId,
    required String variantId,
    required String addressId,
    required num quantity,
    required List<int> activeDays,
    required String window,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    await _client.rpc(
      'save_customer_routine',
      params: {
        'p_routine_id': null,
        'p_product_id': productId,
        'p_variant_id': variantId,
        'p_address_id': addressId,
        'p_quantity': quantity,
        'p_active_days': activeDays,
        'p_delivery_window': window,
        'p_start_date': _date(startDate),
        'p_end_date': endDate == null ? null : _date(endDate),
      },
    );
  }

  Future<void> setStatus(String id, String status) => _client
      .from('routines')
      .update({
        'status': status,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  Future<void> changeQuantity(String id, num quantity, String window) => _client
      .from('routines')
      .update({
        'quantity': quantity,
        'morning_quantity': window == 'morning' ? quantity : 0,
        'evening_quantity': window == 'evening' ? quantity : 0,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  Future<void> updateSchedule({
    required CustomerRoutine routine,
    required String productId,
    required String variantId,
    required String addressId,
    required num quantity,
    required List<int> activeDays,
    required String window,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    await _client.rpc(
      'save_customer_routine',
      params: {
        'p_routine_id': routine.id,
        'p_product_id': productId,
        'p_variant_id': variantId,
        'p_address_id': addressId,
        'p_quantity': quantity,
        'p_active_days': activeDays,
        'p_delivery_window': window,
        'p_start_date': _date(startDate),
        'p_end_date': endDate == null ? null : _date(endDate),
      },
    );
  }

  Future<void> skipNext(CustomerRoutine routine) async {
    var candidate = DateTime.now().add(const Duration(days: 1));
    while (!routine.activeDays.contains(candidate.weekday)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    await _client.from('routine_overrides').upsert({
      'routine_id': routine.id,
      'date': _date(candidate),
      'exception_type': 'skip',
      'skip': true,
      'reason': 'Skipped by customer',
    }, onConflict: 'routine_id,date');
  }

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
