import 'package:apni_dairy/features/admin/data/admin_repository.dart';
import 'package:apni_dairy/features/admin/data/admin_operations_repository.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final adminRepositoryProvider = Provider<AdminRepository?>((ref) {
  final client = ref.watch(supabaseBootstrapProvider).client;
  return client == null ? null : AdminRepository(client);
});

final adminOperationsRepositoryProvider = Provider<AdminOperationsRepository?>((
  ref,
) {
  final client = ref.watch(supabaseBootstrapProvider).client;
  return client == null ? null : AdminOperationsRepository(client);
});

final adminAccessProvider = FutureProvider.autoDispose<AdminAccess>((ref) {
  return ref.watch(adminRepositoryProvider)!.fetchAccess();
});

final adminOverviewProvider = FutureProvider.autoDispose<AdminOverviewMetrics>((
  ref,
) {
  return ref.watch(adminRepositoryProvider)!.fetchOverview();
});

final adminPreparationProvider = FutureProvider.autoDispose
    .family<List<PreparationItem>, DateTime>((ref, date) {
      return ref.watch(adminRepositoryProvider)!.fetchPreparation(date);
    });
