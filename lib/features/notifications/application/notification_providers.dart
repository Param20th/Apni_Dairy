import 'package:apni_dairy/features/notifications/data/notifications_repository.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepository(ref.watch(supabaseBootstrapProvider).client!);
});

final customerNotificationsProvider =
    StreamProvider.autoDispose<List<CustomerNotification>>((ref) {
      return ref.watch(notificationsRepositoryProvider).watchMine();
    });

final unreadNotificationsProvider = Provider<int>((ref) {
  return ref
          .watch(customerNotificationsProvider)
          .valueOrNull
          ?.where((notification) => !notification.read)
          .length ??
      0;
});
