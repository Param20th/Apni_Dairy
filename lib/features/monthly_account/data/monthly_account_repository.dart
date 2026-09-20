import 'package:supabase_flutter/supabase_flutter.dart';

class MonthlyAccountRepository {
  const MonthlyAccountRepository(this.client);
  final SupabaseClient client;

  Future<List<Map<String, dynamic>>> fetchAccounts() async {
    final rows = await client
        .from('monthly_accounts')
        .select(
          '*,monthly_account_entries(*,orders(order_items(quantity,product_name_hi,product_name_en,products(name_hi,name_en))))',
        )
        .order('month', ascending: false);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }
}
