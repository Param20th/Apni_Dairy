// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CheckoutRepository {
  CheckoutRepository(this.client);
  final SupabaseClient client;

  Future<Map<String, dynamic>?> customer() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return null;
    final row = await client
        .from('customers')
        .select('*')
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : Map<String, dynamic>.from(row);
  }

  Future<List<Map<String, dynamic>>> addresses() async {
    final rows = await client
        .from('addresses')
        .select('*')
        .order('is_default', ascending: false);
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<List<Map<String, dynamic>>> activeAreas() async {
    final rows = await client
        .from('service_areas')
        .select('*')
        .eq('active', true)
        .order('name');
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<List<Map<String, dynamic>>> activeSlots(DateTime date) async {
    final value = await client.rpc(
      'available_delivery_slots',
      params: {'p_delivery_date': _date(date)},
    );
    final rows = value as List;
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<void> saveCustomerIdentity({
    required String name,
    required String mobile,
  }) async {
    final user = client.auth.currentUser;
    if (user == null) throw StateError('Checkout session is unavailable.');
    await client.from('customers').upsert({
      'id': user.id,
      'name': name.trim(),
      'phone': normalizeIndianMobile(mobile),
      'email': user.email,
      'status': 'active',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<String> saveAddress({
    String? id,
    required String house,
    required String street,
    required String locality,
    required String postalCode,
    String? landmark,
  }) async {
    await client
        .from('addresses')
        .update({'is_default': false})
        .eq('customer_id', client.auth.currentUser!.id);
    final values = {
      'customer_id': client.auth.currentUser!.id,
      'house_number': house,
      'street': street,
      'locality': locality,
      'postal_code': postalCode,
      'landmark': landmark,
      'is_default': true,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (id == null) {
      final row = await client
          .from('addresses')
          .insert(values)
          .select('id')
          .single();
      return '${row['id']}';
    } else {
      await client.from('addresses').update(values).eq('id', id);
      return id;
    }
  }

  Future<void> deleteAddress(String id) async {
    await client.from('addresses').delete().eq('id', id);
  }

  Future<void> setDefaultAddress(String id) async {
    final userId = client.auth.currentUser!.id;
    await client
        .from('addresses')
        .update({'is_default': false})
        .eq('customer_id', userId);
    await client.from('addresses').update({'is_default': true}).eq('id', id);
  }

  Future<String> placeOrder({
    required Iterable<CartItem> items,
    required String addressId,
    required DateTime date,
    required String window,
    required String paymentMethod,
    required String paymentPlan,
    String? note,
    String? coupon,
    required String requestId,
  }) async {
    final result = await client.rpc(
      'create_customer_order',
      params: {
        'p_items': items
            .map(
              (item) => {
                'variant_id': item.variant.id,
                'quantity': item.quantity,
              },
            )
            .toList(),
        'p_address_id': addressId,
        'p_scheduled_date': _date(date),
        'p_delivery_window': window,
        'p_payment_method': paymentMethod,
        'p_payment_plan': paymentPlan,
        'p_customer_note': note,
        'p_client_request_id': requestId,
        'p_coupon_code': coupon,
      },
    );
    return '${(result as Map)['id']}';
  }

  static String normalizeIndianMobile(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length == 12)
      digits = digits.substring(2);
    if (digits.startsWith('0') && digits.length == 11)
      digits = digits.substring(1);
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(digits)) {
      throw const FormatException(
        'Enter a valid 10-digit Indian mobile number.',
      );
    }
    return '+91$digits';
  }

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
