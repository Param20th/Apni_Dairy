import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/widgets/apni_brand_logo.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final boot = ref.read(supabaseBootstrapProvider);
      final user = boot.client?.auth.currentUser;
      if (!boot.isConfigured || boot.error != null) {
        context.go('/configuration');
      } else if (user != null &&
          !user.isAnonymous &&
          user.appMetadata['internal_admin_gate'] != true) {
        context.go('/home');
      } else {
        context.go('/onboarding');
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ColoredBox(
      color: AppColors.milkWhite,
      child: Center(
        child: Semantics(
          label: 'अपनी डेयरी शुरू हो रही है',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ApniBrandLogo(size: 260),
              SizedBox(height: 24),
              CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    ),
  );
}
