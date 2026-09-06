import 'package:apni_dairy/features/subscriptions/data/routine_repository.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final routineRepositoryProvider = Provider<RoutineRepository?>((ref) {
  final client = ref.watch(supabaseBootstrapProvider).client;
  return client == null ? null : RoutineRepository(client);
});

final customerRoutinesProvider =
    FutureProvider.autoDispose<List<CustomerRoutine>>((ref) {
      return ref.watch(routineRepositoryProvider)!.fetchMine();
    });
