import 'package:apni_dairy/features/auth/data/auth_repository.dart';
import 'package:apni_dairy/services/storage/local_identity_store.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final localIdentityStoreProvider = Provider((ref) => LocalIdentityStore());
final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  final client = ref.watch(supabaseBootstrapProvider).client;
  return client == null
      ? null
      : AuthRepository(client, ref.watch(localIdentityStoreProvider));
});
final authUserProvider = StreamProvider<User?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  if (repository == null) return Stream<User?>.value(null);
  return repository.authChanges
      .map((event) => event.session?.user)
      .startWith(repository.currentUser);
});

extension _Prepend<T> on Stream<T> {
  Stream<T> startWith(T value) async* {
    yield value;
    yield* this;
  }
}
