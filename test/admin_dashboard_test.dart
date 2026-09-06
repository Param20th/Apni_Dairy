import 'package:apni_dairy/features/admin/application/admin_providers.dart';
import 'package:apni_dairy/features/admin/data/admin_repository.dart';
import 'package:apni_dairy/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('signed-out admin route shows the password gate', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminAccessProvider.overrideWith(
            (ref) async => const AdminAccess(allowed: false),
          ),
        ],
        child: const MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Store Control Center'), findsOneWidget);
    expect(find.text('Admin password'), findsOneWidget);
    expect(find.text('Open dashboard'), findsOneWidget);
  });

  test('overview metrics parse real RPC values', () {
    final metrics = AdminOverviewMetrics.fromJson({
      'business_date': '2026-09-05',
      'today_orders': 0,
      'scheduled_deliveries': 0,
      'pending_orders': 0,
      'low_stock': 0,
      'out_of_stock': 0,
      'today_revenue': 0,
    });

    expect(metrics.businessDate, DateTime(2026, 9, 5));
    expect(metrics.todayOrders, 0);
    expect(metrics.todayRevenue, 0);
  });
}
