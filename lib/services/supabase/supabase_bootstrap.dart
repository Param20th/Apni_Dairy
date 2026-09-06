import 'package:apni_dairy/core/config/app_environment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabaseBootstrapProvider = Provider<SupabaseBootstrapResult>(
  (ref) => throw StateError('Supabase bootstrap was not initialized.'),
);

class SupabaseBootstrapResult {
  const SupabaseBootstrapResult._({
    required this.isConfigured,
    this.client,
    this.error,
  });
  const SupabaseBootstrapResult.notConfigured() : this._(isConfigured: false);
  const SupabaseBootstrapResult.ready(SupabaseClient client)
    : this._(isConfigured: true, client: client);
  const SupabaseBootstrapResult.failed(Object error)
    : this._(isConfigured: true, error: error);
  final bool isConfigured;
  final SupabaseClient? client;
  final Object? error;
  bool get isReady => client != null;
}

abstract final class SupabaseBootstrap {
  static Future<SupabaseBootstrapResult> initialize(
    AppEnvironment environment,
  ) async {
    if (!environment.isSupabaseConfigured) {
      return const SupabaseBootstrapResult.notConfigured();
    }
    try {
      final instance = await Supabase.initialize(
        url: environment.supabaseUrl,
        publishableKey: environment.supabaseAnonKey,
      );
      return SupabaseBootstrapResult.ready(instance.client);
    } catch (error) {
      return SupabaseBootstrapResult.failed(error);
    }
  }
}
