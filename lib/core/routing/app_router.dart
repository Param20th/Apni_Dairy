import 'package:apni_dairy/core/widgets/foundation_screen.dart';
import 'package:apni_dairy/features/auth/presentation/mobile_pin_auth_screen.dart';
import 'package:apni_dairy/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:apni_dairy/features/cart/presentation/cart_screen.dart';
import 'package:apni_dairy/features/home/presentation/home_screen.dart';
import 'package:apni_dairy/features/guest_extra_milk/presentation/mehman_screen.dart';
import 'package:apni_dairy/features/onboarding/presentation/onboarding_screen.dart';
import 'package:apni_dairy/features/orders/presentation/orders_screen.dart';
import 'package:apni_dairy/features/orders/presentation/order_detail_screen.dart';
import 'package:apni_dairy/features/orders/presentation/checkout_screen.dart';
import 'package:apni_dairy/features/profile/presentation/account_screen.dart';
import 'package:apni_dairy/features/profile/presentation/addresses_screen.dart';
import 'package:apni_dairy/features/products/presentation/categories_screen.dart';
import 'package:apni_dairy/features/products/presentation/product_detail_screen.dart';
import 'package:apni_dairy/features/products/presentation/products_screen.dart';
import 'package:apni_dairy/features/shared/presentation/configuration_screen.dart';
import 'package:apni_dairy/features/shared/presentation/not_found_screen.dart';
import 'package:apni_dairy/features/splash/presentation/splash_screen.dart';
import 'package:apni_dairy/features/subscriptions/presentation/schedule_screen.dart';
import 'package:apni_dairy/features/bulk_orders/presentation/bulk_order_screen.dart';
import 'package:apni_dairy/features/monthly_account/presentation/monthly_account_screen.dart';
import 'package:apni_dairy/features/notifications/presentation/notifications_screen.dart';
import 'package:apni_dairy/features/source_story/presentation/source_story_screen.dart';
import 'package:apni_dairy/features/support/presentation/help_support_screen.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final bootstrap = ref.watch(supabaseBootstrapProvider);
  return GoRouter(
    initialLocation: '/splash',
    errorBuilder: (context, state) => const NotFoundScreen(),
    redirect: (context, state) {
      final path = state.uri.path;
      const setupPaths = {'/splash', '/configuration'};
      if (!_isKnownPath(path)) return null;
      if ((!bootstrap.isConfigured || bootstrap.error != null) &&
          !setupPaths.contains(path)) {
        return '/configuration';
      }
      final user = bootstrap.client?.auth.currentUser;
      final authenticated =
          user != null &&
          !user.isAnonymous &&
          user.appMetadata['internal_admin_gate'] != true;
      const public = {
        '/splash',
        '/configuration',
        '/onboarding',
        '/login',
        '/admin',
        '/home',
        '/categories',
        '/products',
        '/cart',
        '/checkout',
        '/mehman',
      };
      if (RegExp(r'^/products/[^/]+$').hasMatch(path)) return null;
      if (!public.contains(path) && !authenticated) return '/login';
      if (authenticated && path == '/login') return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (c, s) => const SplashScreen()),
      GoRoute(
        path: '/configuration',
        builder: (c, s) => ConfigurationScreen(failed: bootstrap.error != null),
      ),
      GoRoute(path: '/onboarding', builder: (c, s) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (c, s) => const MobilePinAuthScreen()),
      GoRoute(path: '/admin', builder: (c, s) => const AdminDashboardScreen()),
      GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
      GoRoute(path: '/categories', builder: (c, s) => const CategoriesScreen()),
      GoRoute(
        path: '/products',
        builder: (c, s) =>
            ProductsScreen(categoryId: s.uri.queryParameters['category']),
      ),
      GoRoute(
        path: '/products/:productId',
        builder: (c, s) =>
            ProductDetailScreen(productId: s.pathParameters['productId']!),
      ),
      GoRoute(path: '/cart', builder: (c, s) => const CartScreen()),
      GoRoute(path: '/checkout', builder: (c, s) => const CheckoutScreen()),
      GoRoute(path: '/orders', builder: (c, s) => const OrdersScreen()),
      GoRoute(
        path: '/orders/:orderId',
        builder: (c, s) =>
            OrderDetailScreen(orderId: s.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/recurring-milk',
        builder: (c, s) => const ScheduleScreen(),
      ),
      GoRoute(path: '/mehman', builder: (c, s) => const MehmanScreen()),
      GoRoute(path: '/bulk-order', builder: (c, s) => const BulkOrderScreen()),
      GoRoute(
        path: '/source-story',
        builder: (c, s) =>
            SourceStoryScreen(productId: s.uri.queryParameters['product']),
      ),
      GoRoute(path: '/profile', builder: (c, s) => const AccountScreen()),
      GoRoute(path: '/addresses', builder: (c, s) => const AddressesScreen()),
      GoRoute(
        path: '/notifications',
        builder: (c, s) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/monthly-account',
        builder: (c, s) => const MonthlyAccountScreen(),
      ),
      _page(
        '/voice',
        'बोलकर ऑर्डर करें',
        'सुनना, समझना, जाँचना और फिर पुष्टि।',
        Icons.mic_outlined,
      ),
      GoRoute(
        path: '/help',
        builder: (c, s) =>
            HelpSupportScreen(orderId: s.uri.queryParameters['order']),
      ),
    ],
  );
});

GoRoute _page(String path, String title, String description, IconData icon) =>
    GoRoute(
      path: path,
      builder: (c, s) =>
          FoundationScreen(title: title, description: description, icon: icon),
    );

bool _isKnownPath(String path) =>
    const {
      '/splash',
      '/configuration',
      '/onboarding',
      '/login',
      '/admin',
      '/home',
      '/categories',
      '/products',
      '/cart',
      '/checkout',
      '/orders',
      '/recurring-milk',
      '/mehman',
      '/bulk-order',
      '/source-story',
      '/profile',
      '/addresses',
      '/notifications',
      '/monthly-account',
      '/voice',
      '/help',
    }.contains(path) ||
    RegExp(r'^/products/[^/]+$').hasMatch(path) ||
    RegExp(r'^/orders/[^/]+$').hasMatch(path);
