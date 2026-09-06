// Context use after dialogs is guarded before user-visible updates.
// ignore_for_file: use_build_context_synchronously, curly_braces_in_flow_control_structures

import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/subscriptions/application/routine_providers.dart';
import 'package:apni_dairy/features/subscriptions/data/routine_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(customerRoutinesProvider);
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(
        title: const Text('मेरा शेड्यूल'),
        actions: [
          IconButton(
            tooltip: 'नई नियमित delivery',
            onPressed: () => _createRoutine(context, ref),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 2),
      body: routines.when(
        loading: () => const LoadingState(label: 'शेड्यूल लोड हो रहा है…'),
        error: (_, _) => ErrorState(
          title: 'शेड्यूल नहीं खुला',
          message: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
          onRetry: () => ref.invalidate(customerRoutinesProvider),
        ),
        data: (items) => ResponsivePage(
          child: items.isEmpty
              ? EmptyState(
                  title: 'अभी कोई नियमित शेड्यूल नहीं है',
                  message: 'नियमित सामान चुनने के लिए उपलब्ध उत्पाद देखें। शेड्यूल बनाते समय आपकी पुष्टि ली जाएगी।',
                  icon: Icons.calendar_month_outlined,
                  action: FilledButton.icon(
                    onPressed: () => _createRoutine(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('नियमित delivery शुरू करें'),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'नियमित डिलीवरी',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'यहाँ केवल आपके खाते में सेव असली शेड्यूल दिखते हैं।',
                      style: TextStyle(color: AppColors.mutedText),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ...items.map(
                      (routine) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _RoutineCard(routine: routine, ref: ref),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.routine, required this.ref});

  final CustomerRoutine routine;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_repeat_rounded,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  routine.productName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _StatusChip(status: routine.status),
              PopupMenuButton<String>(
                tooltip: 'Schedule actions',
                onSelected: (action) =>
                    _routineAction(context, ref, routine, action),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: routine.status == 'paused' ? 'resume' : 'pause',
                    child: Text(
                      routine.status == 'paused' ? 'Resume' : 'Pause',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'skip',
                    child: Text('Skip next delivery'),
                  ),
                  const PopupMenuItem(
                    value: 'quantity',
                    child: Text('Change quantity'),
                  ),
                  const PopupMenuItem(
                    value: 'cancel',
                    child: Text('Cancel schedule'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('कुल मात्रा: ${_number(routine.quantity)}'),
          if (routine.morningQuantity > 0)
            Text('सुबह: ${_number(routine.morningQuantity)}'),
          if (routine.eveningQuantity > 0)
            Text('शाम: ${_number(routine.eveningQuantity)}'),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${_days(routine.activeDays)} • शुरू: ${_date(routine.startDate)}',
            style: const TextStyle(color: AppColors.mutedText),
          ),
        ],
      ),
    ),
  );

  static String _number(num value) => value % 1 == 0
      ? value.toInt().toString()
      : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

  static String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String _days(List<int> days) {
    if (days.length == 7) return 'हर दिन';
    const names = {
      1: 'सोम',
      2: 'मंगल',
      3: 'बुध',
      4: 'गुरु',
      5: 'शुक्र',
      6: 'शनि',
      7: 'रवि',
    };
    return days
        .map((day) => names[day] ?? '')
        .where((day) => day.isNotEmpty)
        .join(', ');
  }
}

Future<void> _routineAction(
  BuildContext context,
  WidgetRef ref,
  CustomerRoutine routine,
  String action,
) async {
  final repo = ref.read(routineRepositoryProvider)!;
  try {
    if (action == 'pause' || action == 'resume')
      await repo.setStatus(routine.id, action == 'pause' ? 'paused' : 'active');
    if (action == 'skip') await repo.skipNext(routine);
    if (action == 'cancel') await repo.setStatus(routine.id, 'cancelled');
    if (action == 'quantity') {
      final controller = TextEditingController(text: '${routine.quantity}');
      final value = await showDialog<num>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Change quantity'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Quantity'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialog, num.tryParse(controller.text)),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (value == null || value <= 0) return;
      await repo.changeQuantity(routine.id, value, routine.deliveryWindow);
    }
    ref.invalidate(customerRoutinesProvider);
    if (context.mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Schedule updated')));
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Schedule could not be updated.'),
          backgroundColor: AppColors.error,
        ),
      );
  }
}

Future<void> _createRoutine(BuildContext context, WidgetRef ref) async {
  final repo = ref.read(routineRepositoryProvider)!;
  try {
    final values = await Future.wait([
      repo.routineProducts(),
      repo.addresses(),
      repo.slots(),
    ]);
    final products = values[0], addresses = values[1], slots = values[2];
    if (products.isEmpty || addresses.isEmpty || slots.isEmpty) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Add a saved address and make sure routine products and delivery slots are available.',
            ),
          ),
        );
      return;
    }
    String productId = '${products.first['id']}';
    List<Map<String, dynamic>> variantsFor(String id) =>
        ((products.firstWhere((p) => p['id'] == id)['product_variants']
                    as List?) ??
                const [])
            .map((v) => Map<String, dynamic>.from(v as Map))
            .where((v) {
              final inventory = v['inventory'];
              final row = inventory is Map
                  ? inventory
                  : inventory is List && inventory.isNotEmpty
                  ? inventory.first as Map
                  : null;
              return row != null && (row['quantity'] as num? ?? 0) > 0;
            })
            .toList();
    var variants = variantsFor(productId);
    if (variants.isEmpty) throw StateError('No routine variant is in stock.');
    String variantId = '${variants.first['id']}',
        addressId = '${addresses.first['id']}',
        window = '${slots.first['slot_type']}';
    bool daily = true;
    final days = <int>{1, 2, 3, 4, 5, 6, 7};
    final quantity = TextEditingController(text: '1');
    DateTime start = DateTime.now().add(const Duration(days: 1));
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, set) => AlertDialog(
          title: const Text('नियमित दूध delivery'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: productId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Product'),
                    items: products
                        .map(
                          (p) => DropdownMenuItem(
                            value: '${p['id']}',
                            child: Text(
                              '${p['name_hi']} / ${p['name_en'] ?? ''}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => set(() {
                      productId = value!;
                      variants = variantsFor(productId);
                      variantId = '${variants.first['id']}';
                    }),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: variantId,
                    decoration: const InputDecoration(labelText: 'Variant'),
                    items: variants
                        .map(
                          (v) => DropdownMenuItem(
                            value: '${v['id']}',
                            child: Text('${v['pack_size']} ${v['unit']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => set(() => variantId = value!),
                  ),
                  TextField(
                    controller: quantity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: addressId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Address'),
                    items: addresses
                        .map(
                          (a) => DropdownMenuItem(
                            value: '${a['id']}',
                            child: Text(
                              '${a['house_number'] ?? ''} ${a['street']}, ${a['locality']}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => set(() => addressId = value!),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: window,
                    decoration: const InputDecoration(
                      labelText: 'Delivery slot',
                    ),
                    items: slots
                        .map(
                          (s) => DropdownMenuItem(
                            value: '${s['slot_type']}',
                            child: Text('${s['name_hi']} / ${s['name_en']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => set(() => window = value!),
                  ),
                  SwitchListTile(
                    value: daily,
                    onChanged: (value) => set(() {
                      daily = value;
                      if (daily)
                        days.addAll({1, 2, 3, 4, 5, 6, 7});
                      else
                        days.clear();
                    }),
                    title: const Text('Every day'),
                  ),
                  if (!daily)
                    Wrap(
                      spacing: 6,
                      children:
                          const [
                                'Mon',
                                'Tue',
                                'Wed',
                                'Thu',
                                'Fri',
                                'Sat',
                                'Sun',
                              ]
                              .asMap()
                              .entries
                              .map(
                                (e) => FilterChip(
                                  label: Text(e.value),
                                  selected: days.contains(e.key + 1),
                                  onSelected: (selected) => set(
                                    () => selected
                                        ? days.add(e.key + 1)
                                        : days.remove(e.key + 1),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                  ListTile(
                    title: const Text('Start date'),
                    subtitle: Text('${start.day}/${start.month}/${start.year}'),
                    trailing: const Icon(Icons.calendar_today_outlined),
                    onTap: () async {
                      final chosen = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now().add(const Duration(days: 1)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDate: start,
                      );
                      if (chosen != null) set(() => start = chosen);
                    },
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
              child: const Text('Start schedule'),
            ),
          ],
        ),
      ),
    );
    final parsed = num.tryParse(quantity.text);
    quantity.dispose();
    if (saved != true || parsed == null || parsed <= 0 || days.isEmpty) return;
    await repo.create(
      productId: productId,
      variantId: variantId,
      addressId: addressId,
      quantity: parsed,
      activeDays: days.toList()..sort(),
      window: window,
      startDate: start,
    );
    ref.invalidate(customerRoutinesProvider);
    if (context.mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Regular delivery started')));
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Regular delivery could not be created.'),
          backgroundColor: AppColors.error,
        ),
      );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final paused = status == 'paused';
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(paused ? 'रुका हुआ' : 'चालू'),
      backgroundColor: paused ? Colors.grey.shade200 : AppColors.lightGreen,
      side: BorderSide.none,
    );
  }
}
