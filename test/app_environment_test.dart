import 'package:apni_dairy/core/config/app_environment.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads local Supabase configuration when dart-defines are absent', () {
    dotenv.loadFromString(
      envString: '''
SUPABASE_URL="  https://example.supabase.co  "
SUPABASE_ANON_KEY="  sb_publishable_test_key  "
''',
    );

    final environment = AppEnvironment.fromDefines();

    expect(environment.supabaseUrl, 'https://example.supabase.co');
    expect(environment.supabaseAnonKey, 'sb_publishable_test_key');
    expect(environment.isSupabaseConfigured, isTrue);
  });
}
