// Context use after awaited dialogs is guarded by checking the same widget context.
// ignore_for_file: use_build_context_synchronously, curly_braces_in_flow_control_structures

import 'dart:convert';
import 'dart:async';

import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/apni_brand_logo.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/features/admin/application/admin_providers.dart';
import 'package:apni_dairy/features/admin/data/admin_operations_repository.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

enum AdminSection {
  overview('Overview', Icons.dashboard_outlined),
  business('Business Settings', Icons.store_outlined),
  orders('Orders', Icons.receipt_long_outlined),
  products('Products', Icons.local_drink_outlined),
  categories('Categories', Icons.category_outlined),
  inventory('Inventory', Icons.inventory_2_outlined),
  schedules('Delivery Schedules', Icons.event_repeat_outlined),
  customers('Customers', Icons.people_outline),
  offers('Offers and Pop-ups', Icons.campaign_outlined),
  content('App Content', Icons.article_outlined),
  appearance('Appearance', Icons.palette_outlined),
  payments('Payments', Icons.payments_outlined),
  areas('Service Areas', Icons.location_on_outlined),
  notifications('Notifications', Icons.notifications_outlined),
  activity('Activity Log', Icons.history_outlined),
  settings('Settings', Icons.settings_outlined);

  const AdminSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class AdminControlCenter extends ConsumerStatefulWidget {
  const AdminControlCenter({required this.role, super.key});
  final String role;

  @override
  ConsumerState<AdminControlCenter> createState() => _AdminControlCenterState();
}

class _AdminControlCenterState extends ConsumerState<AdminControlCenter> {
  AdminSection section = AdminSection.overview;
  int revision = 0;

  void open(AdminSection value) => setState(() => section = value);
  void refresh() => setState(() => revision++);

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(adminOperationsRepositoryProvider)!;
    return Scaffold(
      backgroundColor: AppColors.milkWhite,
      appBar: AppBar(
        title: Text(section.label),
        actions: [
          TextButton.icon(
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Customer app'),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: () async {
              await ref.read(adminRepositoryProvider)!.signOut();
              ref.invalidate(adminAccessProvider);
              if (context.mounted) context.go('/admin');
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: MediaQuery.sizeOf(context).width < 900
          ? Drawer(
              child: SafeArea(
                child: _Navigation(
                  selected: section,
                  role: widget.role,
                  onSelected: (s) {
                    Navigator.pop(context);
                    open(s);
                  },
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: Row(
          children: [
            if (MediaQuery.sizeOf(context).width >= 900)
              SizedBox(
                width: 260,
                child: _Navigation(
                  selected: section,
                  role: widget.role,
                  onSelected: open,
                ),
              ),
            if (MediaQuery.sizeOf(context).width >= 900)
              const VerticalDivider(width: 1),
            Expanded(
              child: KeyedSubtree(
                key: ValueKey('${section.name}-$revision'),
                child: _section(repo),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(AdminOperationsRepository repo) => switch (section) {
    AdminSection.overview => _Overview(repo: repo, onOpen: open),
    AdminSection.business => _Business(repo: repo, refresh: refresh),
    AdminSection.orders => _Orders(repo: repo, refresh: refresh),
    AdminSection.products => _Products(repo: repo, refresh: refresh),
    AdminSection.categories => _Categories(repo: repo, refresh: refresh),
    AdminSection.inventory => _Inventory(repo: repo, refresh: refresh),
    AdminSection.schedules => _Schedules(repo: repo, refresh: refresh),
    AdminSection.customers => _Customers(repo: repo, refresh: refresh),
    AdminSection.offers => _Offers(repo: repo, refresh: refresh),
    AdminSection.content => _Content(repo: repo, refresh: refresh),
    AdminSection.appearance => _Appearance(repo: repo, refresh: refresh),
    AdminSection.payments => _Payments(repo: repo, refresh: refresh),
    AdminSection.areas => _Areas(repo: repo, refresh: refresh),
    AdminSection.notifications => _Notifications(repo: repo, refresh: refresh),
    AdminSection.activity => _Activity(repo: repo),
    AdminSection.settings => _Settings(repo: repo, refresh: refresh),
  };
}

class _Navigation extends StatelessWidget {
  const _Navigation({
    required this.selected,
    required this.role,
    required this.onSelected,
  });
  final AdminSection selected;
  final String role;
  final ValueChanged<AdminSection> onSelected;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: ApniBrandLogo(size: 88),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            children: [
              for (final item in AdminSection.values)
                Semantics(
                  selected: selected == item,
                  child: ListTile(
                    selected: selected == item,
                    selectedTileColor: AppColors.lightGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    leading: Icon(item.icon),
                    title: Text(item.label),
                    onTap: () => onSelected(item),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              role.replaceAll('_', ' '),
              style: const TextStyle(color: AppColors.mutedText),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Overview extends ConsumerWidget {
  const _Overview({required this.repo, required this.onOpen});
  final AdminOperationsRepository repo;
  final ValueChanged<AdminSection> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(adminOverviewProvider)
      .when(
        loading: () =>
            const LoadingState(label: 'Live business data लोड हो रहा है…'),
        error: (_, _) => ErrorState(
          title: 'Dashboard नहीं खुला',
          message: 'Supabase connection और admin permission जाँचें।',
          onRetry: () => ref.invalidate(adminOverviewProvider),
        ),
        data: (m) {
          final metrics = <(String, String, IconData)>[
            ('Orders today', '${m.todayOrders}', Icons.today_outlined),
            ('Pending', '${m.pendingOrders}', Icons.pending_actions_outlined),
            ('Confirmed', '${m.confirmedOrders}', Icons.task_alt_outlined),
            (
              'Out for delivery',
              '${m.outForDeliveryOrders}',
              Icons.delivery_dining_outlined,
            ),
            ('Completed', '${m.completedOrders}', Icons.done_all),
            ('Cancelled', '${m.cancelledOrders}', Icons.cancel_outlined),
            ('Today revenue', '₹${m.todayRevenue}', Icons.currency_rupee),
            (
              'Monthly revenue',
              '₹${m.monthlyRevenue}',
              Icons.calendar_month_outlined,
            ),
            (
              'Active schedules',
              '${m.scheduledDeliveries}',
              Icons.event_repeat_outlined,
            ),
            ('Low stock', '${m.lowStock}', Icons.warning_amber_outlined),
            (
              'Out of stock',
              '${m.outOfStock}',
              Icons.remove_shopping_cart_outlined,
            ),
            ('Active customers', '${m.activeCustomers}', Icons.people_outline),
          ];
          return _Page(
            title: 'आज का व्यवसाय',
            subtitle: DateFormat.yMMMMd().format(m.businessDate),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final x in metrics)
                      SizedBox(
                        width: 230,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.lightGreen,
                                  child: Icon(
                                    x.$3,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        x.$1,
                                        style: const TextStyle(
                                          color: AppColors.mutedText,
                                        ),
                                      ),
                                      Text(
                                        x.$2,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Quick actions',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _Quick(
                      'Add product',
                      Icons.add_box_outlined,
                      () => onOpen(AdminSection.products),
                    ),
                    _Quick(
                      'Pending orders',
                      Icons.pending_actions,
                      () => onOpen(AdminSection.orders),
                    ),
                    _Quick(
                      'Update stock',
                      Icons.inventory_outlined,
                      () => onOpen(AdminSection.inventory),
                    ),
                    _Quick(
                      'Create offer',
                      Icons.campaign_outlined,
                      () => onOpen(AdminSection.offers),
                    ),
                    _Quick(
                      'Add announcement',
                      Icons.announcement_outlined,
                      () => onOpen(AdminSection.content),
                    ),
                    _Quick(
                      'Today’s schedule',
                      Icons.event_outlined,
                      () => onOpen(AdminSection.schedules),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                _OverviewLiveLists(repo: repo),
              ],
            ),
          );
        },
      );
}

class _Quick extends StatelessWidget {
  const _Quick(this.label, this.icon, this.onPressed);
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon),
    label: Text(label),
  );
}

class _OverviewLiveLists extends StatelessWidget {
  const _OverviewLiveLists({required this.repo});
  final AdminOperationsRepository repo;

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<List<Map<String, dynamic>>>>(
    future: Future.wait([repo.orders(), repo.schedules()]),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return const LinearProgressIndicator();
      final recent = snapshot.data![0].take(5).toList();
      final upcoming = snapshot.data![1]
          .where((row) => row['status'] == 'active')
          .take(5)
          .toList();
      final orderPanel = _Cards(
        rows: recent,
        empty: 'No recent orders.',
        builder: (row) => ListTile(
          title: Text('Order ${row['id']}'),
          subtitle: Text(
            '${row['status']} • ₹${row['total']} • ${row['created_at']}',
          ),
        ),
      );
      final schedulePanel = _Cards(
        rows: upcoming,
        empty: 'No upcoming deliveries.',
        builder: (row) => ListTile(
          title: Text(
            '${_nested(row['customers'], 'name') ?? 'Customer'} • ${_nested(row['products'], 'name_hi') ?? 'Product'}',
          ),
          subtitle: Text(
            '${row['next_delivery_date'] ?? 'Date pending'} • ${row['time_slot_start']}–${row['time_slot_end']}',
          ),
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent orders and upcoming deliveries',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 760
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: orderPanel),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: schedulePanel),
                    ],
                  )
                : Column(
                    children: [
                      orderPanel,
                      const SizedBox(height: AppSpacing.md),
                      schedulePanel,
                    ],
                  ),
          ),
        ],
      );
    },
  );
}

class _Orders extends StatefulWidget {
  const _Orders({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  State<_Orders> createState() => _OrdersState();
}

class _OrdersState extends State<_Orders> {
  String query = '';
  String status = 'all';
  StreamSubscription<List<Map<String, dynamic>>>? _orderSubscription;
  Set<String> _knownOrders = {};
  bool _receivedInitialOrderSnapshot = false;

  @override
  void initState() {
    super.initState();
    _orderSubscription = widget.repo.orderChanges().listen((rows) {
      final ids = rows.map((row) => '${row['id']}').toSet();
      if (_receivedInitialOrderSnapshot) {
        final fresh = ids.difference(_knownOrders);
        if (fresh.isNotEmpty && mounted) {
          SystemSound.play(SystemSoundType.alert);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${fresh.length} new order${fresh.length == 1 ? '' : 's'} received',
              ),
            ),
          );
          setState(() {});
        }
      }
      _knownOrders = ids;
      _receivedInitialOrderSnapshot = true;
    });
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<List<Map<String, dynamic>>>(
    stream: widget.repo.orderChanges(),
    builder: (context, snapshot) => FutureBuilder<List<Map<String, dynamic>>>(
      future: widget.repo.orders(),
      builder: (context, full) {
        if (!full.hasData) {
          return full.hasError
              ? ErrorState(
                  title: 'Orders नहीं खुले',
                  message: '${full.error}',
                  onRetry: widget.refresh,
                )
              : const LoadingState(label: 'Orders लोड हो रहे हैं…');
        }
        final rows = full.data!.where((r) {
          final hay =
              '${r['id']} ${_nested(r['customers'], 'name')} ${_nested(r['customers'], 'phone')}'
                  .toLowerCase();
          return hay.contains(query.toLowerCase()) &&
              (status == 'all' || r['status'] == status);
        }).toList();
        return _Page(
          title: 'Live orders',
          subtitle: '${rows.length} matching orders',
          actions: [
            SizedBox(
              width: 260,
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Search ID, name or phone',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            DropdownButton<String>(
              value: status,
              items:
                  [
                        'all',
                        'received',
                        'confirmed',
                        'preparing',
                        'out_for_delivery',
                        'delivered',
                        'cancelled',
                        'failed_delivery',
                      ]
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Text(v.replaceAll('_', ' ')),
                        ),
                      )
                      .toList(),
              onChanged: (v) => setState(() => status = v!),
            ),
          ],
          child: _Cards(
            rows: rows,
            empty: 'No genuine orders match these filters.',
            builder: (r) => ListTile(
              leading: CircleAvatar(
                child: Text('${r['id']}'.substring(0, 2).toUpperCase()),
              ),
              title: Text(
                '${_nested(r['customers'], 'name') ?? 'Customer'} • ₹${r['total'] ?? 0}',
              ),
              subtitle: Text(
                '${_nested(r['customers'], 'phone') ?? 'No mobile'} • ${_orderAddress(r)}\n'
                '${_orderItems(r)}\n'
                '${r['created_at']} • ${r['delivery_window']} • ${r['payment_method'] ?? 'payment not set'} • ${r['payment_status']} • ${r['status']}',
              ),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                tooltip: 'Order actions',
                onSelected: (value) => _orderAction(context, r, value),
                itemBuilder: (_) =>
                    [
                          'details',
                          'confirmed',
                          'preparing',
                          'out_for_delivery',
                          'delivered',
                          'cancelled',
                          'payment',
                        ]
                        .map(
                          (v) => PopupMenuItem(
                            value: v,
                            child: Text(v.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
              ),
            ),
          ),
        );
      },
    ),
  );

  Future<void> _orderAction(
    BuildContext context,
    Map<String, dynamic> order,
    String action,
  ) async {
    if (action == 'details') {
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('Order ${order['id']}'),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: SelectableText(
                const JsonEncoder.withIndent('  ').convert(order),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    String? note;
    String? cancellation;
    if (action == 'cancelled') {
      cancellation = await _ask(context, 'Cancel order', 'Cancellation reason');
      if (cancellation == null) return;
    }
    if (action == 'payment') {
      await widget.repo.updateOrder('${order['id']}', paymentStatus: 'paid');
    } else {
      await widget.repo.updateOrder(
        '${order['id']}',
        status: action,
        note: note,
        cancellationReason: cancellation,
      );
    }
    if (mounted) {
      _success(context, 'Order updated');
      setState(() {});
    }
  }
}

String _orderAddress(Map<String, dynamic> order) {
  final address = _map(order['addresses']);
  if (address == null) return 'No address';
  return '${address['house_number'] ?? ''} ${address['street'] ?? ''}, ${address['locality'] ?? ''} ${address['postal_code'] ?? ''}'
      .trim();
}

String _orderItems(Map<String, dynamic> order) {
  final items = (order['order_items'] as List? ?? const []);
  if (items.isEmpty) return 'No items';
  return items
      .map((item) {
        final row = Map<String, dynamic>.from(item as Map);
        final product = _map(row['products']);
        return '${product?['name_hi'] ?? 'Product'} × ${row['quantity']}';
      })
      .join(', ');
}

class _Business extends StatelessWidget {
  const _Business({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: repo.business(),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const LoadingState(label: 'Business settings loading…');
      }
      if (snapshot.hasError) {
        return ErrorState(
          title: 'Business settings unavailable',
          message: 'Check the connection and try again.',
          onRetry: refresh,
        );
      }
      final row = snapshot.data;
      return _Page(
        title: row == null ? 'Complete Business Setup' : 'Business Settings',
        subtitle: row == null
            ? 'Create the one business record required before adding products.'
            : 'This business is automatically assigned to every new product.',
        actions: [
          FilledButton.icon(
            onPressed: () => _editBusiness(context, repo, row, refresh),
            icon: Icon(row == null ? Icons.add_business : Icons.edit_outlined),
            label: Text(row == null ? 'Complete setup' : 'Edit business'),
          ),
        ],
        child: row == null
            ? const EmptyState(
                title: 'Complete Business Setup',
                message: 'Add the shop name, contact and address. No demo details will be created.',
                icon: Icons.store_outlined,
              )
            : Card(
                child: ListTile(
                  leading: Icon(
                    row['active'] == true
                        ? Icons.storefront
                        : Icons.storefront_outlined,
                    color: row['active'] == true
                        ? AppColors.primaryGreen
                        : AppColors.mutedText,
                  ),
                  title: Text(
                    '${row['name_hi'] ?? row['name']} • ${row['name']}',
                  ),
                  subtitle: Text(
                    '${row['phone'] ?? 'No phone'} • ${row['postal_code'] ?? 'No PIN'}\n${row['address']}, ${row['locality']}',
                  ),
                  isThreeLine: true,
                  trailing: Chip(
                    label: Text(row['active'] == true ? 'Active' : 'Inactive'),
                  ),
                ),
              ),
      );
    },
  );
}

class _Products extends StatelessWidget {
  const _Products({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.products(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Products', refresh);
      return _Page(
        title: 'Products',
        subtitle:
            'Add, edit, archive, restore, duplicate, price and image controls.',
        actions: [
          FilledButton.icon(
            onPressed: () => _editProduct(context, repo, null, refresh),
            icon: const Icon(Icons.add),
            label: const Text('Add product'),
          ),
        ],
        child: _Cards(
          rows: s.data!,
          empty: 'No products in the database.',
          builder: (r) => ListTile(
            leading: _ProductImage(repo: repo, row: r),
            title: Text('${r['name_hi']} • ${r['name_en'] ?? ''}'),
            subtitle: Text(
              '₹${r['price']} • ${r['unit']} • ${r['active'] == true ? 'Visible' : 'Archived'}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') await _editProduct(context, repo, r, refresh);
                if (v == 'variant') {
                  await _editVariant(context, repo, r, refresh);
                }
                if (v == 'image') {
                  final path = await pickAndUploadImage(
                    context,
                    repo,
                    'product-images',
                  );
                  if (path != null) {
                    await repo.addProductImage(
                      '${r['id']}',
                      path,
                      primary: true,
                    );
                    refresh();
                    if (context.mounted) {
                      _success(context, 'Primary image uploaded');
                    }
                  }
                }
                if (v == 'duplicate') {
                  await repo.duplicateProduct(r);
                  refresh();
                }
                if (v == 'archive' || v == 'restore') {
                  await repo.archiveProduct('${r['id']}', v == 'archive');
                  refresh();
                }
                if (v == 'delete' &&
                    await _confirm(
                      context,
                      'Permanently delete this product?',
                      'Historical references may prevent deletion. Archiving is safer.',
                    )) {
                  try {
                    await repo.deleteProduct('${r['id']}');
                    refresh();
                  } catch (e) {
                    if (context.mounted) {
                      _error(
                        context,
                        'Product is connected to existing records. Archive it instead.',
                      );
                    }
                  }
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit product')),
                const PopupMenuItem(
                  value: 'variant',
                  child: Text('Add size / price'),
                ),
                const PopupMenuItem(
                  value: 'image',
                  child: Text('Upload primary image'),
                ),
                const PopupMenuItem(
                  value: 'duplicate',
                  child: Text('Duplicate'),
                ),
                PopupMenuItem(
                  value: r['active'] == true ? 'archive' : 'restore',
                  child: Text(r['active'] == true ? 'Archive' : 'Restore'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete permanently'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.repo, required this.row});
  final AdminOperationsRepository repo;
  final Map<String, dynamic> row;
  @override
  Widget build(BuildContext context) {
    final images = (row['product_images'] as List? ?? const []);
    if (images.isEmpty) {
      return const CircleAvatar(child: Icon(Icons.local_drink_outlined));
    }
    final primary = images.cast<Map>().firstWhere(
      (x) => x['is_primary'] == true,
      orElse: () => images.first as Map,
    );
    return CircleAvatar(
      backgroundImage: NetworkImage(
        repo.publicUrl('product-images', '${primary['storage_path']}'),
      ),
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.categories(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Categories', refresh);
      return _Page(
        title: 'Categories',
        subtitle: 'Customer categories come directly from Supabase.',
        actions: [
          FilledButton.icon(
            onPressed: () => _editCategory(context, repo, null, refresh),
            icon: const Icon(Icons.add),
            label: const Text('Add category'),
          ),
        ],
        child: _Cards(
          rows: s.data!,
          empty: 'No categories.',
          builder: (r) => ListTile(
            leading: const Icon(Icons.category_outlined),
            title: Text('${r['name_hi']} • ${r['name_en']}'),
            subtitle: Text(
              'Order ${r['sort_position']} • ${r['active'] == true ? 'Visible' : 'Hidden'}',
            ),
            trailing: Wrap(
              children: [
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _editCategory(context, repo, r, refresh),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () async {
                    if (await _confirm(
                      context,
                      'Delete category?',
                      'Only empty categories can be deleted.',
                    )) {
                      try {
                        await repo.deleteCategory('${r['id']}');
                        refresh();
                      } catch (_) {
                        if (context.mounted) {
                          _error(
                            context,
                            'This category contains products and cannot be deleted.',
                          );
                        }
                      }
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _Inventory extends StatelessWidget {
  const _Inventory({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.inventory(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Inventory', refresh);
      return _Page(
        title: 'Inventory',
        subtitle: 'All changes are recorded with admin identity and reason.',
        child: _Cards(
          rows: s.data!,
          empty: 'No product variants have inventory records.',
          builder: (r) {
            final v = _map(r['product_variants']);
            final p = _map(v?['products']);
            return ListTile(
              leading: Icon(
                (r['quantity'] as num? ?? 0) <= 0
                    ? Icons.remove_shopping_cart_outlined
                    : Icons.inventory_2_outlined,
                color: (r['quantity'] as num? ?? 0) <= 0
                    ? AppColors.error
                    : AppColors.primaryGreen,
              ),
              title: Text(
                '${p?['name_hi'] ?? 'Product'} • ${v?['pack_size'] ?? ''} ${v?['unit'] ?? ''}',
              ),
              subtitle: Text(
                'Status: ${r['availability']} • Low at ${r['low_stock_threshold']}',
              ),
              trailing: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${r['quantity']}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    tooltip: 'Adjust stock',
                    onPressed: () async {
                      final result = await _inventoryDialog(context);
                      if (result != null) {
                        try {
                          await repo.adjustInventory(
                            '${r['variant_id']}',
                            result.$1,
                            result.$2,
                            result.$3,
                          );
                          refresh();
                          if (context.mounted) {
                            _success(context, 'Stock updated and logged');
                          }
                        } catch (e) {
                          if (context.mounted) {
                            _error(context, 'Stock could not be adjusted: $e');
                          }
                        }
                      }
                    },
                    icon: const Icon(Icons.tune),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Inventory state',
                    onSelected: (action) async {
                      if (action == 'out') {
                        await repo.setInventory(
                          '${r['variant_id']}',
                          0,
                          r['low_stock_threshold'] as num? ?? 0,
                        );
                      } else {
                        final value = await _ask(
                          context,
                          'Low-stock threshold',
                          'Quantity',
                        );
                        final parsed = num.tryParse(value ?? '');
                        if (parsed == null || parsed < 0) return;
                        await repo.setInventory(
                          '${r['variant_id']}',
                          r['quantity'] as num? ?? 0,
                          parsed,
                        );
                      }
                      refresh();
                      if (context.mounted)
                        _success(context, 'Inventory updated');
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'threshold',
                        child: Text('Set low-stock threshold'),
                      ),
                      PopupMenuItem(
                        value: 'out',
                        child: Text('Mark out of stock'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

class _Schedules extends StatelessWidget {
  const _Schedules({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.schedules(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Schedules', refresh);
      return _Page(
        title: 'Delivery schedules',
        subtitle:
            'Edit future routines and single dates without rewriting history.',
        child: _Cards(
          rows: s.data!,
          empty: 'No recurring schedules.',
          builder: (r) => ListTile(
            leading: const Icon(Icons.event_repeat_outlined),
            title: Text(
              '${_nested(r['customers'], 'name') ?? 'Customer'} • ${_nested(r['products'], 'name_hi') ?? 'Product'}',
            ),
            subtitle: Text(
              '${r['quantity']} ${r['unit'] ?? ''} • ${r['frequency']} • next ${r['next_delivery_date'] ?? 'not scheduled'}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                if (['active', 'paused', 'cancelled'].contains(v)) {
                  await repo.updateSchedule('${r['id']}', {'status': v});
                } else if (v == 'edit') {
                  await _editSchedule(context, repo, r);
                } else {
                  final day = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 180)),
                    initialDate: DateTime.now(),
                  );
                  if (day != null) {
                    if (v == 'skip') {
                      await repo.addScheduleException(
                        '${r['id']}',
                        day,
                        skip: true,
                        reason: 'Admin skip',
                      );
                    }
                    if (v == 'extra') {
                      final q = await _ask(
                        context,
                        'Extra delivery',
                        'Quantity',
                      );
                      final n = num.tryParse(q ?? '');
                      if (n != null && n > 0) {
                        await repo.addScheduleException(
                          '${r['id']}',
                          day,
                          skip: false,
                          quantity: n,
                          reason: 'Admin extra/override',
                        );
                      }
                    }
                  }
                }
                refresh();
              },
              itemBuilder: (_) =>
                  ['edit', 'active', 'paused', 'cancelled', 'skip', 'extra']
                      .map(
                        (v) => PopupMenuItem(
                          value: v,
                          child: Text(v.replaceAll('_', ' ')),
                        ),
                      )
                      .toList(),
            ),
          ),
        ),
      );
    },
  );
}

class _Customers extends StatelessWidget {
  const _Customers({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.customers(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Customers', refresh);
      return _Page(
        title: 'Customers',
        subtitle: 'Customer data remains isolated by RLS.',
        child: _Cards(
          rows: s.data!,
          empty: 'No customers.',
          builder: (r) {
            final orders = (r['orders'] as List? ?? const []);
            final routines = (r['routines'] as List? ?? const [])
                .where((x) => (x as Map)['status'] == 'active')
                .length;
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text('${r['name'] ?? 'Unnamed customer'}'),
              subtitle: Text(
                '${r['phone'] ?? r['email'] ?? 'No contact'} • ${orders.length} orders • $routines active schedules • ${r['status']}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'call' && r['phone'] != null) {
                    await launchUrl(Uri.parse('tel:${r['phone']}'));
                  } else if (v == 'whatsapp' && r['phone'] != null) {
                    await launchUrl(
                      Uri.parse(
                        'https://wa.me/${'${r['phone']}'.replaceAll(RegExp(r'[^0-9]'), '')}',
                      ),
                    );
                  } else {
                    String? reason;
                    if (v == 'blocked') {
                      reason = await _ask(
                        context,
                        'Block customer',
                        'Recorded reason',
                      );
                      if (reason == null) return;
                    }
                    await repo.saveCustomer('${r['id']}', {
                      'status': v,
                      'blocked_reason': reason,
                    });
                    refresh();
                  }
                },
                itemBuilder: (_) => [
                  'active',
                  'paused',
                  'blocked',
                  'call',
                  'whatsapp',
                ].map((v) => PopupMenuItem(value: v, child: Text(v))).toList(),
              ),
            );
          },
        ),
      );
    },
  );
}

class _Offers extends StatelessWidget {
  const _Offers({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.offers(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Offers', refresh);
      return _Page(
        title: 'Offers and pop-ups',
        subtitle: 'Expired offers automatically stop through the read policy.',
        actions: [
          FilledButton.icon(
            onPressed: () => _editOffer(context, repo, null, refresh),
            icon: const Icon(Icons.add),
            label: const Text('Create offer'),
          ),
        ],
        child: _Cards(
          rows: s.data!,
          empty: 'No offers or pop-ups.',
          builder: (r) => ListTile(
            leading: Icon(
              r['offer_type'] == 'popup'
                  ? Icons.web_asset_outlined
                  : Icons.campaign_outlined,
            ),
            title: Text('${r['title_hi']} • ${r['title_en']}'),
            subtitle: Text(
              '${r['offer_type']} • ${r['starts_at']} → ${r['ends_at']} • ${r['active'] == true ? 'Active' : 'Inactive'}',
            ),
            trailing: Wrap(
              children: [
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _editOffer(context, repo, r, refresh),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () async {
                    if (await _confirm(
                      context,
                      'Delete offer?',
                      'Existing redemption history remains protected.',
                    )) {
                      await repo.deleteOffer('${r['id']}');
                      refresh();
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.contentBlocks(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Content', refresh);
      return _Page(
        title: 'App content',
        subtitle:
            'Maintain original Hindi and English text and its exact placement.',
        actions: [
          FilledButton.icon(
            onPressed: () => _editContent(context, repo, null, refresh),
            icon: const Icon(Icons.add),
            label: const Text('Add content block'),
          ),
        ],
        child: _Cards(
          rows: s.data!,
          empty: 'No editable content blocks.',
          builder: (r) => ListTile(
            leading: const Icon(Icons.article_outlined),
            title: Text('${r['title']} (${r['key']})'),
            subtitle: Text(
              '${r['placement']}\n${r['value_hi']}\n${r['value_en']}',
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            trailing: IconButton(
              tooltip: 'Edit',
              onPressed: () => _editContent(context, repo, r, refresh),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
        ),
      );
    },
  );
}

class _Appearance extends StatelessWidget {
  const _Appearance({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: repo.settings(),
        builder: (context, s) {
          if (!s.hasData) return _futureState(s, 'Appearance', refresh);
          Map<String, dynamic>? row;
          for (final x in s.data!) {
            if (x['key'] == 'appearance') row = x;
          }
          final value = _map(row?['value']) ?? {};
          return _Page(
            title: 'Appearance',
            subtitle: 'Controlled tokens only—arbitrary CSS and JavaScript are not accepted.',
            child: _AppearanceForm(
              repo: repo,
              current: value,
              previous: row?['previous_value'],
              onSaved: refresh,
            ),
          );
        },
      );
}

class _Payments extends StatelessWidget {
  const _Payments({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.payments(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Payments', refresh);
      return _Page(
        title: 'Payments',
        subtitle: 'Online payments remain pending until provider verification or manual confirmation.',
        child: _Cards(
          rows: s.data!,
          empty: 'No payment records.',
          builder: (r) => ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: Text('₹${r['amount']} • ${r['status']}'),
            subtitle: Text(
              '${_nested(r['customers'], 'name') ?? 'Customer'} • ${r['payment_method'] ?? r['provider'] ?? 'method not recorded'} • ${r['provider_payment_id'] ?? 'no reference'}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                await repo.updatePayment('${r['id']}', {'status': v});
                refresh();
              },
              itemBuilder: (_) => [
                'pending',
                'paid',
                'failed',
                'refunded',
                'partially_refunded',
              ].map((v) => PopupMenuItem(value: v, child: Text(v))).toList(),
            ),
          ),
        ),
      );
    },
  );
}

class _Areas extends StatelessWidget {
  const _Areas({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.serviceAreas(),
    builder: (context, a) => FutureBuilder<List<Map<String, dynamic>>>(
      future: repo.deliverySlots(),
      builder: (context, b) {
        if (!a.hasData || !b.hasData) {
          return _futureState(a.hasError ? a : b, 'Service areas', refresh);
        }
        return _Page(
          title: 'Service areas and slots',
          subtitle: 'Unsupported postal codes and inactive slots are hidden from customers.',
          actions: [
            FilledButton.icon(
              onPressed: () => _editArea(context, repo, null, refresh),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add area'),
            ),
            OutlinedButton.icon(
              onPressed: () => _editSlot(context, repo, null, refresh),
              icon: const Icon(Icons.add_alarm_outlined),
              label: const Text('Add slot'),
            ),
          ],
          child: Column(
            children: [
              _Cards(
                rows: a.data!,
                empty: 'No delivery areas configured.',
                builder: (r) => ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text('${r['name']} • ${r['postal_code']}'),
                  subtitle: Text(
                    '₹${r['delivery_charge']} delivery • minimum ₹${r['minimum_order']} • ${r['active'] == true ? 'Available' : 'Unavailable'}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Edit',
                    onPressed: () => _editArea(context, repo, r, refresh),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _Cards(
                rows: b.data!,
                empty: 'No delivery slots configured.',
                builder: (r) => ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: Text('${r['name_hi']} • ${r['name_en']}'),
                  subtitle: Text(
                    '${r['start_time']}–${r['end_time']} • max ${r['maximum_orders'] ?? 'unlimited'}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Edit',
                    onPressed: () => _editSlot(context, repo, r, refresh),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _Notifications extends StatelessWidget {
  const _Notifications({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: repo.notifications(),
        builder: (context, s) {
          if (!s.hasData) return _futureState(s, 'Notifications', refresh);
          return _Page(
            title: 'Notifications',
            subtitle: 'Only in-app delivery is treated as supported; SMS/WhatsApp are never marked sent without providers.',
            actions: [
              FilledButton.icon(
                onPressed: () async {
                  final body = await _ask(
                    context,
                    'In-app announcement',
                    'Notification message',
                  );
                  if (body != null) {
                    await repo.createNotification({
                      'type': 'announcement',
                      'title': 'APNI DUKAAN',
                      'body': body,
                      'channel': 'in_app',
                      'status': 'pending',
                    });
                    refresh();
                  }
                },
                icon: const Icon(Icons.add_alert_outlined),
                label: const Text('Create notification'),
              ),
            ],
            child: _Cards(
              rows: s.data!,
              empty: 'No notifications.',
              builder: (r) => ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: Text('${r['title']} • ${r['type']}'),
                subtitle: Text(
                  '${r['body']}\n${r['channel']} • ${r['status']}',
                ),
                isThreeLine: true,
              ),
            ),
          );
        },
      );
}

class _Activity extends StatelessWidget {
  const _Activity({required this.repo});
  final AdminOperationsRepository repo;
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: repo.activity(),
    builder: (context, s) {
      if (!s.hasData) return _futureState(s, 'Activity', () {});
      return _Page(
        title: 'Activity log',
        subtitle: 'Read-only record of important admin actions.',
        child: _Cards(
          rows: s.data!,
          empty: 'No admin activity recorded.',
          builder: (r) => ListTile(
            leading: const Icon(Icons.history_outlined),
            title: Text('${r['action']} • ${r['entity_type']}'),
            subtitle: Text(
              '${r['entity_id'] ?? ''} • ${r['created_at']}\n${jsonEncode(r['details'])}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );
    },
  );
}

class _Settings extends StatelessWidget {
  const _Settings({required this.repo, required this.refresh});
  final AdminOperationsRepository repo;
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: repo.settings(),
        builder: (context, s) {
          if (!s.hasData) return _futureState(s, 'Settings', refresh);
          Map<String, dynamic>? row;
          for (final x in s.data!) {
            if (x['key'] == 'notification_preferences') row = x;
          }
          return _Page(
            title: 'Dashboard settings',
            subtitle: 'Operational preferences stored in Supabase.',
            child: _BooleanSettings(
              repo: repo,
              current: _map(row?['value']) ?? {},
              previous: row?['previous_value'],
              onSaved: refresh,
            ),
          );
        },
      );
}

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.subtitle,
    required this.child,
    this.actions = const [],
  });
  final String title, subtitle;
  final Widget child;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle,
                        style: const TextStyle(color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: actions,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            child,
          ],
        ),
      ),
    ),
  );
}

class _Cards extends StatelessWidget {
  const _Cards({
    required this.rows,
    required this.empty,
    required this.builder,
  });
  final List<Map<String, dynamic>> rows;
  final String empty;
  final Widget Function(Map<String, dynamic>) builder;
  @override
  Widget build(BuildContext context) => rows.isEmpty
      ? Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(empty),
          ),
        )
      : Card(
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                builder(rows[i]),
                if (i < rows.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        );
}

Widget _futureState(
  AsyncSnapshot<Object?> snapshot,
  String title,
  VoidCallback retry,
) => snapshot.hasError
    ? ErrorState(
        title: '$title could not be loaded',
        message: '${snapshot.error}',
        onRetry: retry,
      )
    : LoadingState(label: '$title लोड हो रहा है…');
Map<String, dynamic>? _map(dynamic value) => value is Map
    ? Map<String, dynamic>.from(value)
    : value is List && value.isNotEmpty && value.first is Map
    ? Map<String, dynamic>.from(value.first as Map)
    : null;
dynamic _nested(dynamic value, String key) => _map(value)?[key];

Future<bool> _confirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;
Future<String?> _ask(BuildContext context, String title, String label) async {
  final c = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLines: 3,
        decoration: InputDecoration(labelText: label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, c.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  c.dispose();
  return result?.isEmpty == true ? null : result;
}

void _success(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
void _error(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );

Future<void> _editBusiness(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic>? row,
  VoidCallback refresh,
) async {
  final name = TextEditingController(text: '${row?['name'] ?? ''}');
  final nameHi = TextEditingController(text: '${row?['name_hi'] ?? ''}');
  final phone = TextEditingController(text: '${row?['phone'] ?? ''}');
  final whatsapp = TextEditingController(
    text: '${row?['whatsapp_number'] ?? ''}',
  );
  final address = TextEditingController(text: '${row?['address'] ?? ''}');
  final locality = TextEditingController(text: '${row?['locality'] ?? ''}');
  final pin = TextEditingController(text: '${row?['postal_code'] ?? ''}');
  final description = TextEditingController(
    text: '${row?['description'] ?? ''}',
  );
  bool active = row?['active'] ?? true;
  final formKey = GlobalKey<FormState>();
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: Text(row == null ? 'Complete Business Setup' : 'Edit business'),
        content: SizedBox(
          width: 600,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Business name *',
                    ),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: nameHi,
                    decoration: const InputDecoration(
                      labelText: 'Hindi business name *',
                    ),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone number *',
                    ),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: whatsapp,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'WhatsApp number',
                    ),
                  ),
                  TextFormField(
                    controller: address,
                    decoration: const InputDecoration(labelText: 'Address *'),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: locality,
                    decoration: const InputDecoration(
                      labelText: 'Locality / city *',
                    ),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(labelText: 'PIN code *'),
                    validator: (value) =>
                        RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Enter a 6-digit PIN',
                  ),
                  TextFormField(
                    controller: description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Business description',
                    ),
                  ),
                  SwitchListTile(
                    value: active,
                    onChanged: (value) => set(() => active = value),
                    title: const Text('Business active'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(dialog, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (saved == true) {
    try {
      await repo.saveBusiness({
        'name': name.text.trim(),
        'name_hi': nameHi.text.trim(),
        'phone': phone.text.trim(),
        'whatsapp_number': whatsapp.text.trim().isEmpty
            ? null
            : whatsapp.text.trim(),
        'address': address.text.trim(),
        'locality': locality.text.trim(),
        'postal_code': pin.text.trim(),
        'description': description.text.trim().isEmpty
            ? null
            : description.text.trim(),
        'active': active,
        'verified': true,
      }, id: row?['id'] as String?);
      refresh();
      if (context.mounted) _success(context, 'Business settings saved');
    } catch (_) {
      if (context.mounted)
        _error(context, 'Business settings could not be saved.');
    }
  }
  for (final c in [
    name,
    nameHi,
    phone,
    whatsapp,
    address,
    locality,
    pin,
    description,
  ]) {
    c.dispose();
  }
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

Future<void> _editProduct(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic>? row,
  VoidCallback refresh,
) async {
  final dairy = row?['dairy_id'] ?? await repo.defaultDairyId();
  if (dairy == null) {
    if (context.mounted) {
      _error(
        context,
        'Create or verify a dairy record before adding products.',
      );
    }
    return;
  }
  final categories = await repo.categories();
  if (categories.isEmpty) {
    if (context.mounted)
      _error(context, 'Create a category before adding products.');
    return;
  }
  final variants = (row?['product_variants'] as List? ?? const []);
  final firstVariant = variants.isEmpty
      ? null
      : Map<String, dynamic>.from(variants.first as Map);
  final inventoryValue = firstVariant?['inventory'];
  final inventory = inventoryValue is Map
      ? Map<String, dynamic>.from(inventoryValue)
      : inventoryValue is List && inventoryValue.isNotEmpty
      ? Map<String, dynamic>.from(inventoryValue.first as Map)
      : null;
  final hi = TextEditingController(text: '${row?['name_hi'] ?? ''}'),
      en = TextEditingController(text: '${row?['name_en'] ?? ''}'),
      price = TextEditingController(text: '${row?['price'] ?? ''}'),
      unit = TextEditingController(text: '${row?['unit'] ?? 'litre'}'),
      size = TextEditingController(text: '${row?['size'] ?? 1}'),
      descHi = TextEditingController(text: '${row?['description_hi'] ?? ''}'),
      descEn = TextEditingController(text: '${row?['description_en'] ?? ''}'),
      mrp = TextEditingController(
        text: '${firstVariant?['mrp'] ?? row?['mrp'] ?? row?['price'] ?? ''}',
      ),
      sku = TextEditingController(text: '${firstVariant?['sku'] ?? ''}'),
      stock = TextEditingController(text: '${inventory?['quantity'] ?? 0}'),
      threshold = TextEditingController(
        text: '${inventory?['low_stock_threshold'] ?? 0}',
      ),
      tags = TextEditingController(
        text: (row?['tags'] as List? ?? const []).join(', '),
      );
  bool active = row?['active'] ?? true,
      featured = row?['featured'] ?? false,
      schedule = row?['supports_schedule'] ?? true,
      oneTime = row?['supports_one_time'] ?? true;
  String categoryId = '${row?['category_id'] ?? categories.first['id']}';
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: Text(row == null ? 'Add product' : 'Edit product'),
        content: SizedBox(
          width: 640,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: hi,
                  decoration: const InputDecoration(labelText: 'Hindi name *'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: categoryId,
                  isExpanded: true,
                  items: categories
                      .map(
                        (category) => DropdownMenuItem(
                          value: '${category['id']}',
                          child: Text(
                            '${category['name_hi']} / ${category['name_en']}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => set(() => categoryId = value!),
                  decoration: const InputDecoration(labelText: 'Category *'),
                ),
                TextField(
                  controller: en,
                  decoration: const InputDecoration(labelText: 'English name'),
                ),
                TextField(
                  controller: descHi,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Hindi description',
                  ),
                ),
                TextField(
                  controller: descEn,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'English description',
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: price,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Selling price *',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: size,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Pack size *',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: unit,
                        decoration: const InputDecoration(labelText: 'Unit *'),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: mrp,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'MRP *'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: sku,
                        decoration: const InputDecoration(
                          labelText: 'SKU (optional)',
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stock,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stock quantity *',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: threshold,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Low-stock threshold *',
                        ),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: tags,
                  decoration: const InputDecoration(
                    labelText: 'Tags, comma separated',
                  ),
                ),
                SwitchListTile(
                  value: active,
                  onChanged: (v) => set(() => active = v),
                  title: const Text('Visible'),
                ),
                SwitchListTile(
                  value: featured,
                  onChanged: (v) => set(() => featured = v),
                  title: const Text('Featured'),
                ),
                SwitchListTile(
                  value: oneTime,
                  onChanged: (v) => set(() => oneTime = v),
                  title: const Text('One-time ordering'),
                ),
                SwitchListTile(
                  value: schedule,
                  onChanged: (v) => set(() => schedule = v),
                  title: const Text('Routine scheduling'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (ok == true &&
      hi.text.trim().isNotEmpty &&
      num.tryParse(price.text) != null &&
      num.tryParse(mrp.text) != null &&
      num.tryParse(stock.text) != null &&
      num.tryParse(threshold.text) != null &&
      num.tryParse(size.text) != null &&
      unit.text.trim().isNotEmpty &&
      num.parse(price.text) <= num.parse(mrp.text) &&
      num.parse(stock.text) >= 0 &&
      num.parse(threshold.text) >= 0) {
    final productId = await repo.saveProduct({
      'dairy_id': dairy,
      'name_hi': hi.text.trim(),
      'name_en': en.text.trim().isEmpty ? null : en.text.trim(),
      'audio_text_hi': hi.text.trim(),
      'category': row?['category'] ?? 'dairy',
      'category_id': categoryId,
      'size': num.parse(size.text),
      'unit': unit.text.trim(),
      'price': num.parse(price.text),
      'mrp': num.parse(mrp.text),
      'description_hi': descHi.text.trim(),
      'description_en': descEn.text.trim(),
      'tags': tags.text
          .split(',')
          .map((x) => x.trim())
          .where((x) => x.isNotEmpty)
          .toList(),
      'active': active,
      'featured': featured,
      'supports_one_time': oneTime,
      'supports_schedule': schedule,
    }, id: row?['id'] as String?);
    if (firstVariant == null) {
      await repo.saveVariant(
        {
          'product_id': productId,
          'sku': sku.text.trim().isEmpty ? null : sku.text.trim(),
          'unit': unit.text.trim(),
          'pack_size': num.parse(size.text),
          'mrp': num.parse(mrp.text),
          'selling_price': num.parse(price.text),
          'active': active,
        },
        initialStock: num.parse(stock.text),
        lowStockThreshold: num.parse(threshold.text),
      );
    } else {
      await repo.saveVariant({
        'product_id': productId,
        'sku': sku.text.trim().isEmpty ? null : sku.text.trim(),
        'unit': unit.text.trim(),
        'pack_size': num.parse(size.text),
        'mrp': num.parse(mrp.text),
        'selling_price': num.parse(price.text),
        'active': active,
      }, id: '${firstVariant['id']}');
      await repo.setInventory(
        '${firstVariant['id']}',
        num.parse(stock.text),
        num.parse(threshold.text),
      );
    }
    refresh();
    if (context.mounted) _success(context, 'Product saved');
  }
  for (final c in [
    hi,
    en,
    price,
    unit,
    size,
    descHi,
    descEn,
    mrp,
    sku,
    stock,
    threshold,
    tags,
  ]) {
    c.dispose();
  }
}

Future<void> _editCategory(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic>? row,
  VoidCallback refresh,
) async {
  final hi = TextEditingController(text: '${row?['name_hi'] ?? ''}'),
      en = TextEditingController(text: '${row?['name_en'] ?? ''}'),
      order = TextEditingController(text: '${row?['sort_position'] ?? 0}');
  bool active = row?['active'] ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: Text(row == null ? 'Add category' : 'Edit category'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: hi,
                decoration: const InputDecoration(labelText: 'Hindi name *'),
              ),
              TextField(
                controller: en,
                decoration: const InputDecoration(labelText: 'English name *'),
              ),
              TextField(
                controller: order,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Display order'),
              ),
              SwitchListTile(
                value: active,
                onChanged: (v) => set(() => active = v),
                title: const Text('Visible'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (ok == true && hi.text.trim().isNotEmpty && en.text.trim().isNotEmpty) {
    await repo.saveCategory({
      'name_hi': hi.text.trim(),
      'name_en': en.text.trim(),
      'sort_position': int.tryParse(order.text) ?? 0,
      'active': active,
    }, id: row?['id'] as String?);
    refresh();
  }
  hi.dispose();
  en.dispose();
  order.dispose();
}

Future<(num, String, String?)?> _inventoryDialog(BuildContext context) async {
  final amount = TextEditingController(), note = TextEditingController();
  String reason = 'manual_correction';
  final result = await showDialog<(num, String, String?)>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: const Text('Adjust stock'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Change (+ receive / − remove)',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                items:
                    [
                          'supplier_receipt',
                          'return_restock',
                          'damaged',
                          'manual_correction',
                        ]
                        .map(
                          (x) => DropdownMenuItem(
                            value: x,
                            child: Text(x.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
                onChanged: (v) => set(() => reason = v!),
              ),
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final n = num.tryParse(amount.text);
              if (n != null && n != 0) {
                Navigator.pop(dialog, (
                  n,
                  reason,
                  note.text.trim().isEmpty ? null : note.text.trim(),
                ));
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    ),
  );
  amount.dispose();
  note.dispose();
  return result;
}

Future<void> _editOffer(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic>? row,
  VoidCallback refresh,
) async {
  final hi = TextEditingController(text: '${row?['title_hi'] ?? ''}'),
      en = TextEditingController(text: '${row?['title_en'] ?? ''}'),
      value = TextEditingController(text: '${row?['discount_value'] ?? 0}'),
      start = TextEditingController(
        text:
            '${row?['starts_at'] ?? DateTime.now().toUtc().toIso8601String()}',
      ),
      end = TextEditingController(
        text:
            '${row?['ends_at'] ?? DateTime.now().add(const Duration(days: 7)).toUtc().toIso8601String()}',
      );
  String type = '${row?['offer_type'] ?? 'percentage'}';
  bool active = row?['active'] ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: Text(row == null ? 'Create offer or pop-up' : 'Edit offer'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: hi,
                  decoration: const InputDecoration(labelText: 'Hindi title *'),
                ),
                TextField(
                  controller: en,
                  decoration: const InputDecoration(
                    labelText: 'English title *',
                  ),
                ),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items:
                      ['percentage', 'fixed', 'banner', 'announcement', 'popup']
                          .map(
                            (x) => DropdownMenuItem(value: x, child: Text(x)),
                          )
                          .toList(),
                  onChanged: (v) => set(() => type = v!),
                ),
                TextField(
                  controller: value,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Discount value',
                  ),
                ),
                TextField(
                  controller: start,
                  decoration: const InputDecoration(
                    labelText: 'Start (ISO UTC)',
                  ),
                ),
                TextField(
                  controller: end,
                  decoration: const InputDecoration(labelText: 'End (ISO UTC)'),
                ),
                SwitchListTile(
                  value: active,
                  onChanged: (v) => set(() => active = v),
                  title: const Text('Active'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (ok == true &&
      hi.text.trim().isNotEmpty &&
      en.text.trim().isNotEmpty &&
      DateTime.tryParse(start.text) != null &&
      DateTime.tryParse(end.text) != null) {
    await repo.saveOffer({
      'title_hi': hi.text.trim(),
      'title_en': en.text.trim(),
      'offer_type': type,
      'discount_value': num.tryParse(value.text) ?? 0,
      'starts_at': DateTime.parse(start.text).toUtc().toIso8601String(),
      'ends_at': DateTime.parse(end.text).toUtc().toIso8601String(),
      'active': active,
    }, id: row?['id'] as String?);
    refresh();
  }
  for (final c in [hi, en, value, start, end]) {
    c.dispose();
  }
}

Future<void> _editContent(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic>? row,
  VoidCallback refresh,
) async {
  final key = TextEditingController(text: '${row?['key'] ?? ''}'),
      title = TextEditingController(text: '${row?['title'] ?? ''}'),
      place = TextEditingController(text: '${row?['placement'] ?? ''}'),
      hi = TextEditingController(text: '${row?['value_hi'] ?? ''}'),
      en = TextEditingController(text: '${row?['value_en'] ?? ''}');
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Edit content block'),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: key,
                enabled: row == null,
                decoration: const InputDecoration(labelText: 'Stable key *'),
              ),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Admin label *'),
              ),
              TextField(
                controller: place,
                decoration: const InputDecoration(
                  labelText: 'Where it appears *',
                ),
              ),
              TextField(
                controller: hi,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Hindi content'),
              ),
              TextField(
                controller: en,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'English content'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (ok == true &&
      RegExp(r'^[a-z0-9_]+$').hasMatch(key.text) &&
      title.text.trim().isNotEmpty &&
      place.text.trim().isNotEmpty) {
    await repo.saveContent({
      'key': key.text,
      'title': title.text.trim(),
      'placement': place.text.trim(),
      'value_hi': hi.text,
      'value_en': en.text,
      'active': true,
    });
    refresh();
  }
  for (final c in [key, title, place, hi, en]) {
    c.dispose();
  }
}

Future<void> _editSchedule(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic> row,
) async {
  final quantity = TextEditingController(text: '${row['quantity']}');
  final start = TextEditingController(
    text: '${row['time_slot_start'] ?? '06:00'}',
  );
  final end = TextEditingController(text: '${row['time_slot_end'] ?? '08:00'}');
  final note = TextEditingController(text: '${row['notes'] ?? ''}');
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Edit future schedule'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: quantity,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
            TextField(
              controller: start,
              decoration: const InputDecoration(labelText: 'Start HH:mm'),
            ),
            TextField(
              controller: end,
              decoration: const InputDecoration(labelText: 'End HH:mm'),
            ),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Internal note'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  final value = num.tryParse(quantity.text);
  if (ok == true && value != null && value > 0) {
    await repo.updateSchedule('${row['id']}', {
      'quantity': value,
      'time_slot_start': start.text,
      'time_slot_end': end.text,
      'notes': note.text.trim().isEmpty ? null : note.text.trim(),
    });
  }
  for (final c in [quantity, start, end, note]) {
    c.dispose();
  }
}

Future<void> _editVariant(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic> product,
  VoidCallback refresh,
) async {
  final size = TextEditingController(text: '${product['size'] ?? 1}');
  final unit = TextEditingController(text: '${product['unit'] ?? 'litre'}');
  final mrp = TextEditingController(
    text: '${product['mrp'] ?? product['price'] ?? ''}',
  );
  final price = TextEditingController(text: '${product['price'] ?? ''}');
  final sku = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text('Add size for ${product['name_hi']}'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: sku,
              decoration: const InputDecoration(labelText: 'SKU (optional)'),
            ),
            TextField(
              controller: size,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Pack size *'),
            ),
            TextField(
              controller: unit,
              decoration: const InputDecoration(labelText: 'Unit *'),
            ),
            TextField(
              controller: mrp,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'MRP *'),
            ),
            TextField(
              controller: price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Selling price *'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  final sizeValue = num.tryParse(size.text),
      mrpValue = num.tryParse(mrp.text),
      priceValue = num.tryParse(price.text);
  if (ok == true &&
      sizeValue != null &&
      sizeValue > 0 &&
      mrpValue != null &&
      priceValue != null &&
      priceValue <= mrpValue &&
      unit.text.trim().isNotEmpty) {
    await repo.saveVariant({
      'product_id': product['id'],
      'sku': sku.text.trim().isEmpty ? null : sku.text.trim(),
      'unit': unit.text.trim(),
      'pack_size': sizeValue,
      'mrp': mrpValue,
      'selling_price': priceValue,
      'active': true,
    });
    refresh();
    if (context.mounted) {
      _success(context, 'Product size and inventory record created');
    }
  }
  for (final controller in [size, unit, mrp, price, sku]) {
    controller.dispose();
  }
}

class _AppearanceForm extends StatefulWidget {
  const _AppearanceForm({
    required this.repo,
    required this.current,
    required this.previous,
    required this.onSaved,
  });
  final AdminOperationsRepository repo;
  final Map<String, dynamic> current;
  final dynamic previous;
  final VoidCallback onSaved;
  @override
  State<_AppearanceForm> createState() => _AppearanceFormState();
}

class _AppearanceFormState extends State<_AppearanceForm> {
  late final fields = <String, TextEditingController>{
    for (final x in [
      'primary',
      'secondary',
      'accent',
      'background',
      'border_radius',
    ])
      x: TextEditingController(
        text:
            '${widget.current[x] ?? ({'primary': '#1F7A4D', 'secondary': '#DDF4E7', 'accent': '#F59E42', 'background': '#FFFDF7', 'border_radius': 20}[x])}',
      ),
  };
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          for (final e in fields.entries)
            TextField(
              controller: e.value,
              decoration: InputDecoration(
                labelText: e.key.replaceAll('_', ' '),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              FilledButton(
                onPressed: () async {
                  final value = {
                    for (final e in fields.entries)
                      e.key: e.key == 'border_radius'
                          ? num.tryParse(e.value.text) ?? 20
                          : e.value.text,
                  };
                  for (final key in [
                    'primary',
                    'secondary',
                    'accent',
                    'background',
                  ]) {
                    if (!RegExp(r'^#[0-9A-Fa-f]{6}$')
                        .hasMatch('${value[key]}')) {
                      _error(context, 'Use six-digit hex colours.');
                      return;
                    }
                  }
                  await widget.repo.saveSetting(
                    'appearance',
                    value,
                    previousValue: widget.current,
                  );
                  widget.onSaved();
                  if (context.mounted) {
                    _success(context, 'Appearance settings saved');
                  }
                },
                child: const Text('Save appearance'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final defaults = {
                    'primary': '#1F7A4D',
                    'secondary': '#DDF4E7',
                    'accent': '#F59E42',
                    'background': '#FFFDF7',
                    'border_radius': 20,
                  };
                  await widget.repo.saveSetting(
                    'appearance',
                    defaults,
                    previousValue: widget.current,
                  );
                  widget.onSaved();
                },
                child: const Text('Reset to defaults'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> _editArea(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic>? row,
  VoidCallback refresh,
) async {
  final name = TextEditingController(text: '${row?['name'] ?? ''}'),
      pin = TextEditingController(text: '${row?['postal_code'] ?? ''}'),
      charge = TextEditingController(text: '${row?['delivery_charge'] ?? 0}'),
      minimum = TextEditingController(text: '${row?['minimum_order'] ?? 0}');
  bool active = row?['active'] ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: Text(row == null ? 'Add service area' : 'Edit service area'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Area name'),
              ),
              TextField(
                controller: pin,
                decoration: const InputDecoration(labelText: 'Postal code'),
              ),
              TextField(
                controller: charge,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Delivery charge'),
              ),
              TextField(
                controller: minimum,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Minimum order'),
              ),
              SwitchListTile(
                value: active,
                onChanged: (v) => set(() => active = v),
                title: const Text('Available'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (ok == true && name.text.trim().isNotEmpty && pin.text.trim().isNotEmpty) {
    await repo.saveServiceArea({
      'name': name.text.trim(),
      'postal_code': pin.text.trim(),
      'delivery_charge': num.tryParse(charge.text) ?? 0,
      'minimum_order': num.tryParse(minimum.text) ?? 0,
      'active': active,
    }, id: row?['id'] as String?);
    refresh();
  }
  for (final c in [name, pin, charge, minimum]) {
    c.dispose();
  }
}

Future<void> _editSlot(
  BuildContext context,
  AdminOperationsRepository repo,
  Map<String, dynamic>? row,
  VoidCallback refresh,
) async {
  final hi = TextEditingController(text: '${row?['name_hi'] ?? ''}'),
      en = TextEditingController(text: '${row?['name_en'] ?? ''}'),
      start = TextEditingController(text: '${row?['start_time'] ?? '06:00'}'),
      end = TextEditingController(text: '${row?['end_time'] ?? '08:00'}'),
      max = TextEditingController(text: '${row?['maximum_orders'] ?? ''}');
  String type = '${row?['slot_type'] ?? 'morning'}';
  bool active = row?['active'] ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: Text(row == null ? 'Add delivery slot' : 'Edit delivery slot'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: hi,
                decoration: const InputDecoration(labelText: 'Hindi name'),
              ),
              TextField(
                controller: en,
                decoration: const InputDecoration(labelText: 'English name'),
              ),
              DropdownButtonFormField<String>(
                initialValue: type,
                items: ['morning', 'evening']
                    .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                    .toList(),
                onChanged: (v) => set(() => type = v!),
              ),
              TextField(
                controller: start,
                decoration: const InputDecoration(labelText: 'Start HH:mm'),
              ),
              TextField(
                controller: end,
                decoration: const InputDecoration(labelText: 'End HH:mm'),
              ),
              TextField(
                controller: max,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Maximum orders'),
              ),
              SwitchListTile(
                value: active,
                onChanged: (value) => set(() => active = value),
                title: const Text('Available'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (ok == true && hi.text.trim().isNotEmpty && en.text.trim().isNotEmpty) {
    await repo.saveDeliverySlot({
      'name_hi': hi.text.trim(),
      'name_en': en.text.trim(),
      'slot_type': type,
      'start_time': start.text,
      'end_time': end.text,
      'maximum_orders': int.tryParse(max.text),
      'active': active,
    }, id: row?['id'] as String?);
    refresh();
  }
  for (final c in [hi, en, start, end, max]) {
    c.dispose();
  }
}

class _BooleanSettings extends StatefulWidget {
  const _BooleanSettings({
    required this.repo,
    required this.current,
    required this.previous,
    required this.onSaved,
  });
  final AdminOperationsRepository repo;
  final Map<String, dynamic> current;
  final dynamic previous;
  final VoidCallback onSaved;
  @override
  State<_BooleanSettings> createState() => _BooleanSettingsState();
}

class _BooleanSettingsState extends State<_BooleanSettings> {
  late final values = <String, bool>{
    for (final k in [
      'new_order_sound',
      'new_order',
      'order_status',
      'low_stock',
      'out_of_stock',
      'new_schedule',
      'failed_payment',
      'cancelled_order',
    ])
      k: widget.current[k] as bool? ?? (k != 'new_order_sound'),
  };
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          for (final e in values.entries)
            SwitchListTile(
              title: Text(e.key.replaceAll('_', ' ')),
              value: e.value,
              onChanged: (v) => setState(() => values[e.key] = v),
            ),
          FilledButton(
            onPressed: () async {
              await widget.repo.saveSetting(
                'notification_preferences',
                values,
                previousValue: widget.current,
              );
              widget.onSaved();
              if (context.mounted) _success(context, 'Settings saved');
            },
            child: const Text('Save settings'),
          ),
        ],
      ),
    ),
  );
}

Future<String?> pickAndUploadImage(
  BuildContext context,
  AdminOperationsRepository repo,
  String bucket,
) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  try {
    final bytes = await file.readAsBytes();
    final name = file.name;
    final extension = name.contains('.') ? name.split('.').last : '';
    return await repo.uploadImage(bucket, bytes, extension);
  } catch (e) {
    if (context.mounted) _error(context, 'Upload failed: $e');
    return null;
  }
}
