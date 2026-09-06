import 'package:apni_dairy/app/app.dart';
import 'package:apni_dairy/core/config/app_environment.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env', isOptional: true);
  final environment = AppEnvironment.fromDefines();
  final bootstrap = await SupabaseBootstrap.initialize(environment);
  runApp(
    ProviderScope(
      overrides: [
        appEnvironmentProvider.overrideWithValue(environment),
        supabaseBootstrapProvider.overrideWithValue(bootstrap),
      ],
      child: const ApniDairyApp(),
    ),
  );
}
