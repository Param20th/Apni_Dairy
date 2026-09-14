import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerNotification {
  const CustomerNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.titleHi,
    required this.body,
    required this.bodyHi,
    required this.relatedOrderId,
    required this.createdAt,
    required this.read,
  });

  final String id;
  final String type;
  final String title;
  final String? titleHi;
  final String body;
  final String? bodyHi;
  final String? relatedOrderId;
  final DateTime createdAt;
  final bool read;
}

class NotificationsRepository {
  const NotificationsRepository(this.client);
  final SupabaseClient client;

  Stream<List<CustomerNotification>> watchMine() {
    final customerId = client.auth.currentUser?.id;
    if (customerId == null) return Stream.value(const []);
    return client
        .from('notifications')
        .stream(primaryKey: const ['id'])
        .eq('channel', 'in_app')
        .order('created_at', ascending: false)
        .asyncMap((rows) async {
          final readRows = await client
              .from('notification_reads')
              .select('notification_id')
              .eq('customer_id', customerId);
          final readIds = readRows
              .map((row) => '${row['notification_id']}')
              .toSet();
          return rows
              .map(
                (row) => CustomerNotification(
                  id: '${row['id']}',
                  type: '${row['type']}',
                  title: '${row['title']}',
                  titleHi: row['title_hi'] as String?,
                  body: '${row['body']}',
                  bodyHi: row['body_hi'] as String?,
                  relatedOrderId: row['related_entity_type'] == 'order'
                      ? row['related_entity_id'] as String?
                      : null,
                  createdAt: DateTime.parse('${row['created_at']}').toLocal(),
                  read: readIds.contains('${row['id']}'),
                ),
              )
              .toList();
        });
  }

  Future<void> markRead(String notificationId) async {
    final customerId = client.auth.currentUser?.id;
    if (customerId == null) throw StateError('Authentication required.');
    await client.from('notification_reads').upsert({
      'notification_id': notificationId,
      'customer_id': customerId,
    });
  }

  Future<void> markAllRead(Iterable<String> ids) async {
    final customerId = client.auth.currentUser?.id;
    if (customerId == null) throw StateError('Authentication required.');
    final values = ids
        .map((id) => {'notification_id': id, 'customer_id': customerId})
        .toList();
    if (values.isNotEmpty) {
      await client.from('notification_reads').upsert(values);
    }
  }
}
