// Context use after dialogs is guarded before user-visible updates.
// ignore_for_file: use_build_context_synchronously, curly_braces_in_flow_control_structures

import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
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
        title: Text(context.copy(hi: 'मेरा शेड्यूल', en: 'My schedule')),
        actions: [
          IconButton(
            tooltip: context.copy(
              hi: 'नई नियमित डिलीवरी',
              en: 'New recurring delivery',
            ),
            onPressed: () => _createRoutine(context, ref),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 2),
      body: routines.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'शेड्यूल लोड हो रहा है…',
            en: 'Loading schedules…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'शेड्यूल नहीं खुला',
            en: 'Schedules could not open',
          ),
          message: context.copy(
            hi: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
            en: 'Check your connection and try again.',
          ),
          onRetry: () => ref.invalidate(customerRoutinesProvider),
        ),
        data: (items) => ResponsivePage(
          child: items.isEmpty
              ? EmptyState(
                  title: context.copy(
                    hi: 'अभी कोई नियमित शेड्यूल नहीं है',
                    en: 'No recurring schedules yet',
                  ),
                  message: context.copy(
                    hi: 'नियमित सामान चुनने के लिए उपलब्ध उत्पाद देखें। शेड्यूल बनाते समय आपकी पुष्टि ली जाएगी।',
                    en: 'Choose an available product and confirm the schedule before it starts.',
                  ),
                  icon: Icons.calendar_month_outlined,
                  action: FilledButton.icon(
                    onPressed: () => _createRoutine(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      context.copy(
                        hi: 'नियमित डिलीवरी शुरू करें',
                        en: 'Start recurring delivery',
                      ),
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.copy(
                        hi: 'नियमित डिलीवरी',
                        en: 'Recurring deliveries',
                      ),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.copy(
                        hi: 'यहाँ केवल आपके खाते में सेव असली शेड्यूल दिखते हैं।',
                        en: 'Only schedules saved to your account appear here.',
                      ),
                      style: const TextStyle(color: AppColors.mutedText),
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
                  routine.productNameFor(
                    Localizations.localeOf(context).languageCode,
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _StatusChip(status: routine.status),
              PopupMenuButton<String>(
                tooltip: context.copy(
                  hi: 'शेड्यूल विकल्प',
                  en: 'Schedule actions',
                ),
                onSelected: (action) =>
                    _routineAction(context, ref, routine, action),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: routine.status == 'paused' ? 'resume' : 'pause',
                    child: Text(
                      routine.status == 'paused'
                          ? context.copy(hi: 'फिर शुरू करें', en: 'Resume')
                          : context.copy(hi: 'रोकें', en: 'Pause'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'skip',
                    child: Text(
                      context.copy(
                        hi: 'अगली डिलीवरी छोड़ें',
                        en: 'Skip next delivery',
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'quantity',
                    child: Text(
                      context.copy(hi: 'मात्रा बदलें', en: 'Change quantity'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(
                      context.copy(hi: 'शेड्यूल बदलें', en: 'Edit schedule'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'cancel',
                    child: Text(
                      context.copy(
                        hi: 'शेड्यूल रद्द करें',
                        en: 'Cancel schedule',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            context.copy(
              hi: 'कुल मात्रा: ${_number(routine.quantity)}',
              en: 'Quantity: ${_number(routine.quantity)}',
            ),
          ),
          if (routine.morningQuantity > 0)
            Text(
              context.copy(
                hi: 'सुबह: ${_number(routine.morningQuantity)}',
                en: 'Morning: ${_number(routine.morningQuantity)}',
              ),
            ),
          if (routine.eveningQuantity > 0)
            Text(
              context.copy(
                hi: 'शाम: ${_number(routine.eveningQuantity)}',
                en: 'Evening: ${_number(routine.eveningQuantity)}',
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${_days(context, routine.activeDays)} • ${context.copy(hi: 'शुरू', en: 'Starts')}: ${_date(routine.startDate)}${routine.nextDeliveryDate == null ? '' : '\n${context.copy(hi: 'अगली डिलीवरी', en: 'Next delivery')}: ${_date(routine.nextDeliveryDate!)}'}',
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

  static String _days(BuildContext context, List<int> days) {
    if (days.length == 7) return context.copy(hi: 'हर दिन', en: 'Every day');
    final names = context.isEnglish
        ? const {
            1: 'Mon',
            2: 'Tue',
            3: 'Wed',
            4: 'Thu',
            5: 'Fri',
            6: 'Sat',
            7: 'Sun',
          }
        : const {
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
          title: Text(context.copy(hi: 'मात्रा बदलें', en: 'Change quantity')),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: context.copy(hi: 'मात्रा', en: 'Quantity'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(context.copy(hi: 'रद्द करें', en: 'Cancel')),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialog, num.tryParse(controller.text)),
              child: Text(context.copy(hi: 'सेव करें', en: 'Save')),
            ),
          ],
        ),
      );
      controller.dispose();
      if (value == null || value <= 0) return;
      await repo.changeQuantity(routine.id, value, routine.deliveryWindow);
    }
    if (action == 'edit') await _editRoutine(context, ref, routine);
    ref.invalidate(customerRoutinesProvider);
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.copy(hi: 'शेड्यूल अपडेट हो गया।', en: 'Schedule updated.'),
          ),
        ),
      );
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.copy(
              hi: 'शेड्यूल अपडेट नहीं हो सका।',
              en: 'Schedule could not be updated.',
            ),
          ),
          backgroundColor: AppColors.error,
        ),
      );
  }
}

Future<void> _editRoutine(
  BuildContext context,
  WidgetRef ref,
  CustomerRoutine routine,
) async {
  final repo = ref.read(routineRepositoryProvider)!;
  final values = await Future.wait([
    repo.routineProducts(),
    repo.addresses(),
    repo.slots(),
  ]);
  final products = values[0];
  final addresses = values[1];
  final slots = values[2];
  if (products.isEmpty || addresses.isEmpty || slots.isEmpty) {
    throw StateError('Schedule options are unavailable.');
  }
  String productId = routine.productId;
  List<Map<String, dynamic>> variantsFor(String id) =>
      ((products.firstWhere((p) => '${p['id']}' == id)['product_variants']
                  as List?) ??
              const [])
          .map((value) => Map<String, dynamic>.from(value as Map))
          .where((variant) {
            final inventory = variant['inventory'];
            final row = inventory is Map
                ? inventory
                : inventory is List && inventory.isNotEmpty
                ? inventory.first as Map
                : null;
            return row != null && (row['quantity'] as num? ?? 0) > 0;
          })
          .toList();
  var variants = variantsFor(productId);
  if (variants.isEmpty)
    throw StateError('The scheduled product is unavailable.');
  String variantId = variants.any((v) => '${v['id']}' == routine.variantId)
      ? routine.variantId!
      : '${variants.first['id']}';
  String addressId = addresses.any((a) => '${a['id']}' == routine.addressId)
      ? routine.addressId!
      : '${addresses.first['id']}';
  String window =
      slots.any((s) => '${s['slot_type']}' == routine.deliveryWindow)
      ? routine.deliveryWindow
      : '${slots.first['slot_type']}';
  final quantity = TextEditingController(text: '${routine.quantity}');
  var endDate = routine.endDate;
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, set) => AlertDialog(
        title: Text(context.copy(hi: 'शेड्यूल बदलें', en: 'Edit schedule')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: productId,
                isExpanded: true,
                items: products
                    .map(
                      (p) => DropdownMenuItem(
                        value: '${p['id']}',
                        child: Text(
                          context.isEnglish
                              ? '${p['name_en'] ?? p['name_hi']}'
                              : '${p['name_hi']}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => set(() {
                  productId = value!;
                  variants = variantsFor(productId);
                  variantId = '${variants.first['id']}';
                }),
                decoration: InputDecoration(
                  labelText: context.copy(hi: 'उत्पाद', en: 'Product'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: variantId,
                items: variants
                    .map(
                      (v) => DropdownMenuItem(
                        value: '${v['id']}',
                        child: Text('${v['pack_size']} ${v['unit']}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => set(() => variantId = value!),
                decoration: InputDecoration(
                  labelText: context.copy(hi: 'पैक', en: 'Variant'),
                ),
              ),
              TextField(
                controller: quantity,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.copy(hi: 'मात्रा', en: 'Quantity'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: addressId,
                isExpanded: true,
                items: addresses
                    .map(
                      (a) => DropdownMenuItem(
                        value: '${a['id']}',
                        child: Text(
                          '${a['house_number'] ?? ''} ${a['street'] ?? ''}, ${a['locality'] ?? ''}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => set(() => addressId = value!),
                decoration: InputDecoration(
                  labelText: context.copy(hi: 'पता', en: 'Address'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: window,
                items: slots
                    .map(
                      (s) => DropdownMenuItem(
                        value: '${s['slot_type']}',
                        child: Text(
                          context.isEnglish
                              ? '${s['name_en']}'
                              : '${s['name_hi']}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => set(() => window = value!),
                decoration: InputDecoration(
                  labelText: context.copy(
                    hi: 'डिलीवरी स्लॉट',
                    en: 'Delivery slot',
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  context.copy(
                    hi: 'समाप्ति तारीख (वैकल्पिक)',
                    en: 'End date (optional)',
                  ),
                ),
                subtitle: Text(
                  endDate == null
                      ? context.copy(
                          hi: 'रद्द करने तक जारी',
                          en: 'Continue until cancelled',
                        )
                      : '${endDate!.day}/${endDate!.month}/${endDate!.year}',
                ),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: routine.startDate,
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDate: endDate ?? routine.startDate,
                  );
                  if (picked != null) set(() => endDate = picked);
                },
              ),
              if (endDate != null)
                TextButton(
                  onPressed: () => set(() => endDate = null),
                  child: Text(
                    context.copy(
                      hi: 'समाप्ति तारीख हटाएँ',
                      en: 'Clear end date',
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.copy(hi: 'रद्द करें', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(context.copy(hi: 'सेव करें', en: 'Save')),
          ),
        ],
      ),
    ),
  );
  final parsed = num.tryParse(quantity.text);
  quantity.dispose();
  if (saved != true || parsed == null || parsed <= 0) return;
  await repo.updateSchedule(
    routine: routine,
    productId: productId,
    variantId: variantId,
    addressId: addressId,
    quantity: parsed,
    activeDays: routine.activeDays,
    window: window,
    startDate: routine.startDate,
    endDate: endDate,
  );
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
          SnackBar(
            content: Text(
              context.copy(
                hi: 'पता सेव करें और जाँचें कि नियमित उत्पाद व डिलीवरी स्लॉट उपलब्ध हैं।',
                en: 'Add a saved address and make sure recurring products and delivery slots are available.',
              ),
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
    DateTime? endDate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, set) => AlertDialog(
          title: Text(
            context.copy(
              hi: 'नियमित दूध डिलीवरी',
              en: 'Recurring milk delivery',
            ),
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: productId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.copy(hi: 'उत्पाद', en: 'Product'),
                    ),
                    items: products
                        .map(
                          (p) => DropdownMenuItem(
                            value: '${p['id']}',
                            child: Text(
                              context.isEnglish
                                  ? '${p['name_en'] ?? ''}'
                                  : '${p['name_hi']}',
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
                    decoration: InputDecoration(
                      labelText: context.copy(hi: 'पैक', en: 'Variant'),
                    ),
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
                    decoration: InputDecoration(
                      labelText: context.copy(hi: 'मात्रा', en: 'Quantity'),
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: addressId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.copy(hi: 'पता', en: 'Address'),
                    ),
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
                    decoration: InputDecoration(
                      labelText: context.copy(
                        hi: 'डिलीवरी स्लॉट',
                        en: 'Delivery slot',
                      ),
                    ),
                    items: slots
                        .map(
                          (s) => DropdownMenuItem(
                            value: '${s['slot_type']}',
                            child: Text(
                              context.isEnglish
                                  ? '${s['name_en']}'
                                  : '${s['name_hi']}',
                            ),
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
                    title: Text(context.copy(hi: 'हर दिन', en: 'Every day')),
                  ),
                  if (!daily)
                    Wrap(
                      spacing: 6,
                      children:
                          (context.isEnglish
                                  ? const [
                                      'Mon',
                                      'Tue',
                                      'Wed',
                                      'Thu',
                                      'Fri',
                                      'Sat',
                                      'Sun',
                                    ]
                                  : const [
                                      'सोम',
                                      'मंगल',
                                      'बुध',
                                      'गुरु',
                                      'शुक्र',
                                      'शनि',
                                      'रवि',
                                    ])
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
                    title: Text(
                      context.copy(hi: 'शुरू होने की तारीख', en: 'Start date'),
                    ),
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
                  ListTile(
                    title: Text(
                      context.copy(
                        hi: 'समाप्ति तारीख (वैकल्पिक)',
                        en: 'End date (optional)',
                      ),
                    ),
                    subtitle: Text(
                      endDate == null
                          ? context.copy(
                              hi: 'रद्द करने तक जारी',
                              en: 'Continue until cancelled',
                            )
                          : '${endDate!.day}/${endDate!.month}/${endDate!.year}',
                    ),
                    trailing: const Icon(Icons.event_available_outlined),
                    onTap: () async {
                      final chosen = await showDatePicker(
                        context: context,
                        firstDate: start,
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDate: endDate ?? start,
                      );
                      if (chosen != null) set(() => endDate = chosen);
                    },
                  ),
                  if (endDate != null)
                    TextButton(
                      onPressed: () => set(() => endDate = null),
                      child: Text(
                        context.copy(
                          hi: 'समाप्ति तारीख हटाएँ',
                          en: 'Clear end date',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(context.copy(hi: 'रद्द करें', en: 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(
                context.copy(hi: 'शेड्यूल शुरू करें', en: 'Start schedule'),
              ),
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
      endDate: endDate,
    );
    ref.invalidate(customerRoutinesProvider);
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.copy(
              hi: 'नियमित डिलीवरी शुरू हो गई।',
              en: 'Recurring delivery started.',
            ),
          ),
        ),
      );
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.copy(
              hi: 'नियमित डिलीवरी नहीं बन सकी।',
              en: 'Recurring delivery could not be created.',
            ),
          ),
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
      label: Text(
        paused
            ? context.copy(hi: 'रुका हुआ', en: 'Paused')
            : context.copy(hi: 'चालू', en: 'Active'),
      ),
      backgroundColor: paused ? Colors.grey.shade200 : AppColors.lightGreen,
      side: BorderSide.none,
    );
  }
}
