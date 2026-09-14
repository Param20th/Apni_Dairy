import 'package:apni_dairy/features/support/data/support_repository.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  return SupportRepository(ref.watch(supabaseBootstrapProvider).client!);
});

final businessContactProvider = FutureProvider<BusinessContact>((ref) {
  return ref.watch(supportRepositoryProvider).fetchBusinessContact();
});
