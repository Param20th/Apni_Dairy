import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

final appEnvironmentProvider = Provider<AppEnvironment>(
  (ref) => throw StateError('AppEnvironment was not initialized.'),
);

class AppEnvironment {
  const AppEnvironment({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });
  factory AppEnvironment.fromDefines() {
    const definedUrl = String.fromEnvironment('SUPABASE_URL');
    const definedKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    return AppEnvironment(
      supabaseUrl: (definedUrl.isNotEmpty
              ? definedUrl
              : dotenv.env['SUPABASE_URL'] ?? '')
          .trim(),
      supabaseAnonKey: (definedKey.isNotEmpty
              ? definedKey
              : dotenv.env['SUPABASE_ANON_KEY'] ?? '')
          .trim(),
    );
  }
  final String supabaseUrl;
  final String supabaseAnonKey;
  bool get isSupabaseConfigured {
    final uri = Uri.tryParse(supabaseUrl);
    return uri != null &&
        uri.hasScheme &&
        uri.host.endsWith('.supabase.co') &&
        supabaseAnonKey.trim().isNotEmpty;
  }
}
