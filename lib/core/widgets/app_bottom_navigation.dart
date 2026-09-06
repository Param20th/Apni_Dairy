import 'package:apni_dairy/core/widgets/apni_cart_tray.dart';
import 'package:apni_dairy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AppBottomNavigation extends ConsumerWidget {
  const AppBottomNavigation({required this.currentIndex, super.key});
  final int currentIndex;
  static const _paths = [
    '/home',
    '/categories',
    '/recurring-milk',
    '/orders',
    '/profile',
  ];
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ApniCartTray(),
          NavigationBar(
            selectedIndex: currentIndex,
            onDestinationSelected: (index) => context.go(_paths[index]),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home_rounded),
                label: strings.home,
              ),
              NavigationDestination(
                icon: const Icon(Icons.search_rounded),
                selectedIcon: const Icon(Icons.manage_search_rounded),
                label: strings.explore,
              ),
              NavigationDestination(
                icon: const Icon(Icons.calendar_month_outlined),
                selectedIcon: const Icon(Icons.calendar_month_rounded),
                label: strings.myMilk,
              ),
              NavigationDestination(
                icon: const Icon(Icons.receipt_long_outlined),
                selectedIcon: const Icon(Icons.receipt_long_rounded),
                label: strings.orders,
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline_rounded),
                selectedIcon: const Icon(Icons.person_rounded),
                label: strings.account,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
