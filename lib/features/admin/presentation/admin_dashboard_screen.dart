import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/apni_brand_logo.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/features/admin/application/admin_providers.dart';
import 'package:apni_dairy/features/admin/data/admin_repository.dart';
import 'package:apni_dairy/features/admin/presentation/admin_control_center.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(adminAccessProvider);
    return access.when(
      loading: () => const Scaffold(
        body: LoadingState(label: 'Admin access जाँचा जा रहा है…'),
      ),
      error: (_, _) => Scaffold(
        body: ErrorState(
          title: 'Admin access नहीं जाँचा जा सका',
          message: 'कनेक्शन जाँचें और दोबारा कोशिश करें।',
          onRetry: () => ref.invalidate(adminAccessProvider),
        ),
      ),
      data: (value) => value.allowed
          ? AdminControlCenter(role: value.role ?? 'admin')
          : const _AdminLoginScreen(),
    );
  }
}

class _AdminLoginScreen extends ConsumerStatefulWidget {
  const _AdminLoginScreen();

  @override
  ConsumerState<_AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<_AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)!
          .signInWithGate(_passwordController.text);
      _passwordController.clear();
      ref.invalidate(adminAccessProvider);
    } on AdminLoginException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Admin service is unavailable. Try again.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.milkWhite,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: ApniBrandLogo(size: 128)),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Store Control Center',
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const Text(
                          'Authorized store access only',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.mutedText),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          enabled: !_submitting,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Enter the admin password.'
                              : null,
                          decoration: InputDecoration(
                            labelText: 'Admin password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: _submitting
                                  ? null
                                  : () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: const TextStyle(color: AppColors.error),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        SizedBox(
                          height: AppSizes.buttonHeight,
                          child: FilledButton.icon(
                            onPressed: _submitting ? null : _submit,
                            icon: _submitting
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.login),
                            label: Text(
                              _submitting ? 'Verifying…' : 'Open dashboard',
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton.icon(
                          onPressed: _submitting
                              ? null
                              : () => context.go('/home'),
                          icon: const Icon(Icons.storefront_outlined),
                          label: const Text('Back to customer app'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

// Kept temporarily to preserve the pre-upgrade overview implementation.
// ignore: unused_element
class _AdminControlCenter extends ConsumerWidget {
  const _AdminControlCenter({required this.role});

  final String role;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: AppColors.milkWhite,
    appBar: AppBar(
      title: const Text('Store Control Center'),
      actions: [
        TextButton.icon(
          onPressed: () => context.go('/home'),
          icon: const Icon(Icons.storefront_outlined),
          label: const Text('Customer app'),
        ),
        IconButton(
          tooltip: 'Log out',
          onPressed: () => _signOut(context, ref),
          icon: const Icon(Icons.logout),
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 900;
          final content = _OverviewContent(role: role);
          if (!desktop) return content;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 248, child: _AdminSidebar(role: role)),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          );
        },
      ),
    ),
  );
}

Future<void> _signOut(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(adminRepositoryProvider)!.signOut();
  } finally {
    ref.invalidate(adminAccessProvider);
    if (context.mounted) context.go('/admin');
  }
}

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: ApniBrandLogo(size: 112)),
          const SizedBox(height: AppSpacing.lg),
          const _ActiveNavigationItem(),
          const Spacer(),
          Text(
            _roleLabel(role),
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: AppColors.mutedText),
          ),
        ],
      ),
    ),
  );
}

class _ActiveNavigationItem extends StatelessWidget {
  const _ActiveNavigationItem();

  @override
  Widget build(BuildContext context) => Semantics(
    selected: true,
    child: Container(
      constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: const Row(
        children: [
          Icon(Icons.dashboard_outlined, color: AppColors.primaryGreen),
          SizedBox(width: AppSpacing.sm),
          Text('Overview', style: TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    ),
  );
}

class _OverviewContent extends ConsumerWidget {
  const _OverviewContent({required this.role});

  final String role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(adminOverviewProvider);
    return overview.when(
      loading: () => const LoadingState(label: 'Store data लोड हो रहा है…'),
      error: (_, _) => ErrorState(
        title: 'Dashboard नहीं खुला',
        message: 'Supabase connection या admin permission जाँचें।',
        onRetry: () => ref.invalidate(adminOverviewProvider),
      ),
      data: (metrics) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'APNI DUKAAN',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'आज क्या तैयार करना है?',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  MaterialLocalizations.of(context)
                      .formatFullDate(metrics.businessDate),
                  style: const TextStyle(color: AppColors.mutedText),
                ),
                const SizedBox(height: AppSpacing.xl),
                _MetricsGrid(metrics: metrics),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  'आज की तैयारी',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                _PreparationPanel(date: metrics.businessDate),
                if (MediaQuery.sizeOf(context).width < 900) ...[
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'Access: ${_roleLabel(role)}',
                    style: const TextStyle(color: AppColors.mutedText),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.metrics});

  final AdminOverviewMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final cards = [
      ('आज के ऑर्डर', '${metrics.todayOrders}', Icons.receipt_long_outlined),
      (
        'Scheduled deliveries',
        '${metrics.scheduledDeliveries}',
        Icons.event_repeat_outlined,
      ),
      ('Pending orders', '${metrics.pendingOrders}', Icons.pending_actions),
      ('Low stock', '${metrics.lowStock}', Icons.inventory_2_outlined),
      ('Out of stock', '${metrics.outOfStock}', Icons.remove_shopping_cart),
      ('आज की आय', '₹${metrics.todayRevenue}', Icons.currency_rupee),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 980
            ? 3
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        final width =
            (constraints.maxWidth - (columns - 1) * AppSpacing.md) / columns;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: cards
              .map(
                (card) => SizedBox(
                  width: width,
                  child: _MetricCard(
                    label: card.$1,
                    value: card.$2,
                    icon: card.$3,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          ExcludeSemantics(
            child: CircleAvatar(
              backgroundColor: AppColors.lightGreen,
              foregroundColor: AppColors.primaryGreen,
              child: Icon(icon),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: AppColors.mutedText)),
                const SizedBox(height: AppSpacing.xxs),
                Text(value, style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PreparationPanel extends ConsumerWidget {
  const _PreparationPanel({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preparation = ref.watch(adminPreparationProvider(date));
    return preparation.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: LinearProgressIndicator(),
        ),
      ),
      error: (_, _) => ErrorState(
        title: 'तैयारी सूची नहीं खुली',
        message: 'Schedule data दोबारा लोड करें।',
        onRetry: () => ref.invalidate(adminPreparationProvider(date)),
      ),
      data: (items) => items.isEmpty
          ? const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Text('आज कोई scheduled requirement नहीं है।'),
              ),
            )
          : Card(
              child: Column(
                children: items
                    .map(
                      (item) => ListTile(
                        leading: const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.primaryGreen,
                        ),
                        title: Text(item.productName),
                        subtitle: Text('${item.customers} ग्राहक'),
                        trailing: Text(
                          '${item.quantity} ${item.unit}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
    );
  }
}

String _roleLabel(String role) => switch (role) {
  'super_admin' => 'Super Admin',
  'operations' => 'Operations',
  'inventory_manager' => 'Inventory Manager',
  'delivery_manager' => 'Delivery Manager',
  'customer_support' => 'Customer Support',
  _ => 'Admin',
};
