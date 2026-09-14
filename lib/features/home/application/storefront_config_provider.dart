import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StorefrontConfig {
  const StorefrontConfig({required this.content, required this.offers});
  final Map<String, Map<String, dynamic>> content;
  final List<Map<String, dynamic>> offers;
  String? text(String key, String languageCode) {
    final row = content[key];
    if (row == null) return null;
    final value = row[languageCode == 'hi' ? 'value_hi' : 'value_en'];
    return value is String && value.trim().isNotEmpty ? value : null;
  }
}

final storefrontConfigProvider = FutureProvider.autoDispose<StorefrontConfig>((
  ref,
) async {
  final client = ref.watch(supabaseBootstrapProvider).client!;
  final results = await Future.wait([
    client.from('content_blocks').select('*').eq('active', true),
    client
        .from('offers')
        .select('*')
        .eq('active', true)
        .order('priority', ascending: false),
  ]);
  final content = <String, Map<String, dynamic>>{};
  for (final raw in results[0]) {
    final row = Map<String, dynamic>.from(raw);
    content['${row['key']}'] = row;
  }
  return StorefrontConfig(
    content: content,
    offers: results[1].map((r) => Map<String, dynamic>.from(r)).toList(),
  );
});

final appearanceProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final client = ref.watch(supabaseBootstrapProvider).client;
  if (client == null) return const {};
  final row = await client
      .from('app_settings')
      .select('value')
      .eq('key', 'appearance')
      .maybeSingle();
  final value = row?['value'];
  return value is Map ? Map<String, dynamic>.from(value) : const {};
});

final defaultAddressProvider =
    FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
      final client = ref.watch(supabaseBootstrapProvider).client!;
      if (client.auth.currentUser == null) return null;
      final row = await client
          .from('addresses')
          .select('label,locality,street,is_default')
          .eq('is_default', true)
          .limit(1)
          .maybeSingle();
      return row == null ? null : Map<String, dynamic>.from(row);
    });
