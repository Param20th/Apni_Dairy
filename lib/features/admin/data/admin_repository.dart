import 'package:supabase_flutter/supabase_flutter.dart';

class AdminAccess {
  const AdminAccess({required this.allowed, this.role});

  final bool allowed;
  final String? role;
}

class AdminLoginException implements Exception {
  const AdminLoginException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AdminOverviewMetrics {
  const AdminOverviewMetrics({
    required this.businessDate,
    required this.todayOrders,
    required this.scheduledDeliveries,
    required this.pendingOrders,
    required this.confirmedOrders,
    required this.outForDeliveryOrders,
    required this.completedOrders,
    required this.cancelledOrders,
    required this.lowStock,
    required this.outOfStock,
    required this.todayRevenue,
    required this.monthlyRevenue,
    required this.activeCustomers,
  });

  final DateTime businessDate;
  final int todayOrders;
  final int scheduledDeliveries;
  final int pendingOrders;
  final int confirmedOrders;
  final int outForDeliveryOrders;
  final int completedOrders;
  final int cancelledOrders;
  final int lowStock;
  final int outOfStock;
  final num todayRevenue;
  final num monthlyRevenue;
  final int activeCustomers;

  factory AdminOverviewMetrics.fromJson(Map<String, dynamic> json) =>
      AdminOverviewMetrics(
        businessDate: DateTime.parse(json['business_date'] as String),
        todayOrders: (json['today_orders'] as num).toInt(),
        scheduledDeliveries: (json['scheduled_deliveries'] as num).toInt(),
        pendingOrders: (json['pending_orders'] as num).toInt(),
        confirmedOrders: (json['confirmed_orders'] as num? ?? 0).toInt(),
        outForDeliveryOrders: (json['out_for_delivery_orders'] as num? ?? 0)
            .toInt(),
        completedOrders: (json['completed_orders'] as num? ?? 0).toInt(),
        cancelledOrders: (json['cancelled_orders'] as num? ?? 0).toInt(),
        lowStock: (json['low_stock'] as num).toInt(),
        outOfStock: (json['out_of_stock'] as num).toInt(),
        todayRevenue: json['today_revenue'] as num,
        monthlyRevenue: json['monthly_revenue'] as num? ?? 0,
        activeCustomers: (json['active_customers'] as num? ?? 0).toInt(),
      );
}

class PreparationItem {
  const PreparationItem({
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.customers,
  });

  final String productName;
  final String unit;
  final num quantity;
  final int customers;
}

class AdminRepository {
  AdminRepository(this._client);

  final SupabaseClient _client;

  Future<AdminAccess> fetchAccess() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const AdminAccess(allowed: false);
    final row = await _client
        .from('admin_users')
        .select('role,active,session_valid_until')
        .eq('user_id', userId)
        .maybeSingle();
    final validUntilText = row?['session_valid_until'] as String?;
    final validUntil = validUntilText == null
        ? null
        : DateTime.tryParse(validUntilText);
    return AdminAccess(
      allowed:
          (row?['active'] as bool? ?? false) &&
          validUntil != null &&
          validUntil.isAfter(DateTime.now()),
      role: row?['role'] as String?,
    );
  }

  Future<void> signInWithGate(String password) async {
    try {
      final response = await _client.functions.invoke(
        'admin-login',
        body: {'password': password},
      );
      final data = response.data;
      if (data is! Map) {
        throw const AdminLoginException(
          'Admin service returned an invalid response.',
        );
      }
      final session = data['session'];
      if (session is! Map) {
        throw const AdminLoginException('Admin session was not created.');
      }
      final refreshToken = session['refresh_token'];
      final accessToken = session['access_token'];
      if (refreshToken is! String ||
          refreshToken.isEmpty ||
          accessToken is! String ||
          accessToken.isEmpty) {
        throw const AdminLoginException('Admin session was not created.');
      }
      await _client.auth.setSession(refreshToken, accessToken: accessToken);
      final access = await fetchAccess();
      if (!access.allowed) {
        await _client.auth.signOut();
        throw const AdminLoginException('Admin session could not be verified.');
      }
    } on FunctionException catch (error) {
      final details = error.details;
      final serverMessage = details is Map ? details['error'] : null;
      throw AdminLoginException(
        serverMessage is String && serverMessage.isNotEmpty
            ? serverMessage
            : error.status == 429
            ? 'Too many attempts. Try again later.'
            : 'Password could not be verified.',
      );
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<AdminOverviewMetrics> fetchOverview() async {
    final result = await _client.rpc('admin_overview_metrics');
    return AdminOverviewMetrics.fromJson(result as Map<String, dynamic>);
  }

  Future<List<PreparationItem>> fetchPreparation(DateTime date) async {
    final dateText = _date(date);
    final rows = await _client
        .from('routines')
        .select('customer_id,quantity,unit,products(name_hi)')
        .eq('status', 'active')
        .eq('next_delivery_date', dateText)
        .limit(500);

    final grouped = <String, ({num quantity, Set<String> customers})>{};
    final units = <String, String>{};
    for (final row in rows) {
      final product = row['products'];
      final productRow = product is List && product.isNotEmpty
          ? product.first as Map<String, dynamic>
          : product as Map<String, dynamic>?;
      final name = productRow?['name_hi'] as String? ?? 'उत्पाद';
      final unit = row['unit'] as String? ?? '';
      final key = '$name\u0000$unit';
      final current = grouped[key];
      grouped[key] = (
        quantity: (current?.quantity ?? 0) + (row['quantity'] as num? ?? 0),
        customers: {...?current?.customers, row['customer_id'] as String},
      );
      units[key] = unit;
    }
    return grouped.entries
        .map(
          (entry) => PreparationItem(
            productName: entry.key.split('\u0000').first,
            unit: units[entry.key]!,
            quantity: entry.value.quantity,
            customers: entry.value.customers.length,
          ),
        )
        .toList()
      ..sort((a, b) => a.productName.compareTo(b.productName));
  }

  static String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
