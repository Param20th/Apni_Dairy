import 'package:supabase_flutter/supabase_flutter.dart';

class BusinessContact {
  const BusinessContact({
    required this.name,
    required this.phone,
    required this.whatsapp,
    required this.email,
  });

  final String name;
  final String phone;
  final String whatsapp;
  final String email;

  String get dialNumber => phone.replaceAll(RegExp(r'[^0-9+]'), '');
  String get whatsappNumber {
    var digits = whatsapp.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) digits = '91$digits';
    return digits;
  }
}

class SupportRepository {
  const SupportRepository(this.client);
  final SupabaseClient client;

  Future<BusinessContact> fetchBusinessContact() async {
    final row = await client
        .from('dairies')
        .select('name,phone,whatsapp_number,email')
        .eq('active', true)
        .order('created_at')
        .limit(1)
        .maybeSingle();
    if (row == null) {
      throw StateError('Business contact information has not been configured.');
    }
    final phone = '${row['phone'] ?? ''}'.trim();
    final whatsapp = '${row['whatsapp_number'] ?? phone}'.trim();
    if (phone.isEmpty || whatsapp.isEmpty) {
      throw StateError('Business support phone number is missing.');
    }
    return BusinessContact(
      name: '${row['name'] ?? 'Apani Dairy'}',
      phone: phone,
      whatsapp: whatsapp,
      email: '${row['email'] ?? ''}'.trim(),
    );
  }
}
