import 'package:apni_dairy/app/app.dart';
import 'package:apni_dairy/core/config/app_environment.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('missing Supabase config shows a useful screen, not blank', (
    tester,
  ) async {
    const env = AppEnvironment(supabaseUrl: '', supabaseAnonKey: '');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appEnvironmentProvider.overrideWithValue(env),
          supabaseBootstrapProvider.overrideWithValue(
            const SupabaseBootstrapResult.notConfigured(),
          ),
        ],
        child: const ApniDairyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ऐप सेटअप बाकी है'), findsOneWidget);
    expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
  });

  testWidgets('bad route shows the designed not-found screen', (tester) async {
    const env = AppEnvironment(supabaseUrl: '', supabaseAnonKey: '');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appEnvironmentProvider.overrideWithValue(env),
          supabaseBootstrapProvider.overrideWithValue(
            const SupabaseBootstrapResult.notConfigured(),
          ),
        ],
        child: const ApniDairyApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('ऐप सेटअप बाकी है'))).go('/bad-route');
    await tester.pumpAndSettle();
    expect(find.text('यह पेज नहीं मिला'), findsOneWidget);
    expect(find.text('घर जाएँ'), findsOneWidget);
  });
}
