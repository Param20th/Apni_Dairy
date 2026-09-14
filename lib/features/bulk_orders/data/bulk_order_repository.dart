import 'package:supabase_flutter/supabase_flutter.dart';

class BulkOrderRepository {
  const BulkOrderRepository(this.client);
  final SupabaseClient client;

  Future<void> submit({
    required String details,
    required String quantity,
    required DateTime requiredDate,
    required String contactName,
    required String contactPhone,
    required String contactChannel,
    required String notes,
    required String requestId,
  }) async {
    final customerId = client.auth.currentUser?.id;
    if (customerId == null) throw StateError('Authentication required.');
    await client.from('bulk_enquiries').insert({
      'customer_id': customerId,
      'reason': details.trim(),
      'requested_quantity': quantity.trim(),
      'required_date': _date(requiredDate),
      'contact_name': contactName.trim(),
      'contact_phone': contactPhone.trim(),
      'contact_channel': contactChannel,
      'notes': notes.trim().isEmpty ? null : notes.trim(),
      'client_request_id': requestId,
      'status': 'new',
    });
  }

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
