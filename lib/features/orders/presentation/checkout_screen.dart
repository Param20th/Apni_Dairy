// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/auth/application/auth_providers.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/features/orders/data/checkout_repository.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String? addressId;
  String window = 'morning',
      payment = 'cash_on_delivery',
      paymentPlan = 'pay_now';
  DateTime date = DateTime.now();
  bool submitting = false, addingAddress = false, identityLoaded = false;
  final name = TextEditingController(), mobile = TextEditingController();
  final house = TextEditingController(), street = TextEditingController();
  final locality = TextEditingController(), pin = TextEditingController();
  final note = TextEditingController();
  late final requestId = const Uuid().v4();

  @override
  void dispose() {
    for (final c in [name, mobile, house, street, locality, pin, note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<List<dynamic>> _load(CheckoutRepository repo) async {
    await ref.read(authRepositoryProvider)!.ensureLightweightSession();
    final values = await Future.wait([
      repo.customer(),
      repo.addresses(),
      repo.activeAreas(),
      repo.activeSlots(date),
    ]);
    final customer = values.first as Map<String, dynamic>?;
    if (!identityLoaded && customer != null) {
      name.text = '${customer['name'] ?? ''}';
      mobile.text = '${customer['phone'] ?? ''}'.replaceFirst('+91', '');
      identityLoaded = true;
    }
    return values;
  }

  @override
  Widget build(BuildContext context) {
    final repo = CheckoutRepository(
      ref.watch(supabaseBootstrapProvider).client!,
    );
    final items = ref.watch(cartProvider).values.toList();
    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.copy(hi: 'चेकआउट', en: 'Checkout')),
        ),
        body: EmptyState(
          title: 'कार्ट खाली है',
          message: 'ऑर्डर करने से पहले सामान चुनें।',
          icon: Icons.shopping_bag_outlined,
          action: FilledButton(
            onPressed: () => context.go('/products'),
            child: Text(context.copy(hi: 'सामान देखें', en: 'Browse products')),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(context.copy(hi: 'ऑर्डर पक्का करें', en: 'Confirm order')),
      ),
      body: ResponsivePage(
        child: FutureBuilder<List<dynamic>>(
          future: _load(repo),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return snapshot.hasError
                  ? ErrorState(
                      title: 'Checkout उपलब्ध नहीं',
                      message: _friendlyError(snapshot.error),
                      onRetry: () => setState(() {}),
                    )
                  : const LoadingState(
                      label: 'Delivery options लोड हो रहे हैं…',
                    );
            }
            final addresses = snapshot.data![1] as List<Map<String, dynamic>>;
            final areas = snapshot.data![2] as List<Map<String, dynamic>>;
            final slots = snapshot.data![3] as List<Map<String, dynamic>>;
            if (addressId == null && addresses.isNotEmpty && !addingAddress)
              addressId = '${addresses.first['id']}';
            if (areas.isEmpty)
              return const ErrorState(
                title: 'Delivery अभी configured नहीं है',
                message: 'Store owner को पहले service area जोड़ना होगा।',
              );
            if (slots.isEmpty)
              return ErrorState(
                title: 'इस तारीख के delivery slots भर चुके हैं',
                message: 'कृपया दूसरी तारीख चुनें।',
                onRetry: _pickDate,
              );
            if (!slots.any((slot) => slot['slot_type'] == window))
              window = '${slots.first['slot_type']}';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.copy(
                    hi: 'सामान और मात्रा',
                    en: 'Products and quantity',
                  ),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                ...items.map(
                  (item) => Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.product.nameFor(
                                    Localizations.localeOf(context)
                                        .languageCode,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Text(
                                  '${item.variant.sizeLabel} × ${item.quantity}',
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                  ),
                                ),
                                Text(
                                  context.copy(
                                    hi: 'कुल ${item.variant.totalSizeLabel(item.quantity)} • ₹${item.total}',
                                    en: 'Total ${item.variant.totalSizeLabel(item.quantity)} • ₹${item.total}',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: context.copy(
                              hi: 'मात्रा घटाएँ',
                              en: 'Decrease quantity',
                            ),
                            onPressed: () => ref
                                .read(cartProvider.notifier)
                                .decrement(item.variant.id),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Semantics(
                            label: context.copy(
                              hi: '${item.product.nameFor('hi')} की मात्रा',
                              en: 'Quantity for ${item.product.nameFor('en')}',
                            ),
                            value: '${item.quantity}',
                            child: SizedBox(
                              width: 32,
                              child: Text(
                                '${item.quantity}',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: context.copy(
                              hi: 'मात्रा बढ़ाएँ',
                              en: 'Increase quantity',
                            ),
                            onPressed: item.variant.available
                                ? () => ref
                                      .read(cartProvider.notifier)
                                      .add(item.product, item.variant)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'आपकी जानकारी',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: name,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.copy(hi: 'नाम *', en: 'Name *'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: mobile,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.copy(
                      hi: 'मोबाइल नंबर *',
                      en: 'Mobile number *',
                    ),
                    prefixText: '+91 ',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  context.copy(hi: 'डिलीवरी पता', en: 'Delivery address'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (addresses.isNotEmpty && !addingAddress) ...[
                  DropdownButtonFormField<String>(
                    initialValue: addressId,
                    isExpanded: true,
                    items: addresses
                        .map(
                          (a) => DropdownMenuItem(
                            value: '${a['id']}',
                            child: Text(
                              _addressLabel(a),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => addressId = value),
                    decoration: InputDecoration(
                      labelText: context.copy(
                        hi: 'सहेजा हुआ पता',
                        en: 'Saved address',
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() {
                      addingAddress = true;
                      addressId = null;
                    }),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(
                      context.copy(hi: 'नया पता जोड़ें', en: 'Add new address'),
                    ),
                  ),
                ] else
                  _AddressFields(
                    house: house,
                    street: street,
                    locality: locality,
                    pin: pin,
                  ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: window,
                        items: slots
                            .map(
                              (slot) => DropdownMenuItem(
                                value: '${slot['slot_type']}',
                                child: Text(
                                  Localizations.localeOf(context)
                                              .languageCode ==
                                          'en'
                                      ? '${slot['name_en'] ?? ''}'
                                      : '${slot['name_hi'] ?? ''}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => window = value!),
                        decoration: InputDecoration(
                          labelText: context.copy(
                            hi: 'डिलीवरी समय',
                            en: 'Delivery slot',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: context.copy(
                              hi: 'डिलीवरी तारीख',
                              en: 'Delivery date',
                            ),
                          ),
                          child: Text('${date.day}/${date.month}/${date.year}'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: paymentPlan,
                  items: [
                    DropdownMenuItem(
                      value: 'pay_now',
                      child: Text(
                        context.copy(
                          hi: 'डिलीवरी पर भुगतान',
                          en: 'Pay on delivery',
                        ),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'monthly',
                      child: Text(
                        context.copy(
                          hi: 'महीने के अंत में भुगतान',
                          en: 'Pay at end of month',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => paymentPlan = value!),
                  decoration: InputDecoration(
                    labelText: context.copy(
                      hi: 'भुगतान योजना',
                      en: 'Payment plan',
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (paymentPlan == 'monthly')
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      context.copy(
                        hi: 'यह ऑर्डर आपके मासिक खाते में जुड़ेगा। भुगतान डिलीवरी पर नहीं लिया जाएगा।',
                        en: 'This order will be added to your monthly account and remain unpaid until settlement.',
                      ),
                      style: const TextStyle(color: AppColors.mutedText),
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: payment,
                    items: [
                      DropdownMenuItem(
                        value: 'cash_on_delivery',
                        child: Text(
                          context.copy(
                            hi: 'कैश ऑन डिलीवरी',
                            en: 'Cash on delivery',
                          ),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'upi',
                        child: Text(
                          context.copy(hi: 'मैन्युअल यूपीआई', en: 'Manual UPI'),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => payment = value!),
                    decoration: InputDecoration(
                      labelText: context.copy(
                        hi: 'भुगतान तरीका',
                        en: 'Payment method',
                      ),
                    ),
                  ),
                if (payment == 'upi')
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      context.copy(
                        hi: 'यूपीआई चुना गया है\nभुगतान सत्यापन बाकी है',
                        en: 'UPI selected\nPayment verification pending',
                      ),
                      style: TextStyle(color: AppColors.mutedText),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: note,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: context.copy(
                      hi: 'नोट (वैकल्पिक)',
                      en: 'Note (optional)',
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Card(
                  color: AppColors.lightGreen,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.copy(
                            hi: 'सामान का कुल',
                            en: 'Product subtotal',
                          ),
                        ),
                        Text(
                          '₹${ref.watch(cartTotalProvider)}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: submitting
                      ? null
                      : () => _submit(repo, items, areas),
                  icon: submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.task_alt),
                  label: Text(
                    submitting
                        ? context.copy(
                            hi: 'ऑर्डर भेजा जा रहा है…',
                            en: 'Placing order…',
                          )
                        : context.copy(hi: 'ऑर्डर करें', en: 'Place order'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      initialDate: date,
    );
    if (value != null && mounted) setState(() => date = value);
  }

  Future<void> _submit(
    CheckoutRepository repo,
    Iterable<CartItem> items,
    List<Map<String, dynamic>> areas,
  ) async {
    if (name.text.trim().isEmpty) return _showError('अपना नाम डालें।');
    try {
      CheckoutRepository.normalizeIndianMobile(mobile.text);
    } on FormatException {
      return _showError(
        context.copy(
          hi: 'सही 10 अंकों का भारतीय मोबाइल नंबर डालें।',
          en: 'Enter a valid 10-digit Indian mobile number.',
        ),
      );
    }
    if (addressId == null) {
      if ([house, street, locality, pin].any((c) => c.text.trim().isEmpty))
        return _showError(
          context.copy(
            hi: 'पूरा डिलीवरी पता और पिन कोड डालें।',
            en: 'Enter the complete delivery address and PIN code.',
          ),
        );
      if (!areas.any((area) => '${area['postal_code']}' == pin.text.trim()))
        return _showError(
          context.copy(
            hi: 'अभी इस क्षेत्र में डिलीवरी उपलब्ध नहीं है।',
            en: 'Delivery is currently unavailable in this area.',
          ),
        );
    }
    setState(() => submitting = true);
    try {
      await repo.saveCustomerIdentity(name: name.text, mobile: mobile.text);
      final selectedAddress =
          addressId ??
          await repo.saveAddress(
            house: house.text.trim(),
            street: street.text.trim(),
            locality: locality.text.trim(),
            postalCode: pin.text.trim(),
          );
      final id = await repo.placeOrder(
        items: items,
        addressId: selectedAddress,
        date: date,
        window: window,
        paymentMethod: paymentPlan == 'monthly' ? 'cash_on_delivery' : payment,
        paymentPlan: paymentPlan,
        note: note.text.trim().isEmpty ? null : note.text.trim(),
        requestId: requestId,
      );
      ref.read(cartProvider.notifier).clear();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: AppColors.primaryGreen,
            size: 48,
          ),
          title: Text(context.copy(hi: 'ऑर्डर मिल गया', en: 'Order received')),
          content: Text(
            context.copy(
              hi:
                  'ऑर्डर आईडी: $id${paymentPlan == 'monthly'
                      ? '\nराशि मासिक खाते में जोड़ दी गई है।'
                      : payment == 'upi'
                      ? '\nयूपीआई सत्यापन बाकी है।'
                      : ''}',
              en:
                  'Order ID: $id${paymentPlan == 'monthly'
                      ? '\nThe amount was added to your monthly account.'
                      : payment == 'upi'
                      ? '\nUPI verification pending.'
                      : ''}',
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(context.copy(hi: 'ठीक है', en: 'OK')),
            ),
          ],
        ),
      );
      if (mounted) context.go('/orders');
    } catch (error) {
      _showError(_friendlyError(error));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  void _showError(String message) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text(message)),
      );
  }

  String _friendlyError(Object? error) {
    final text = '$error'.toLowerCase();
    if (text.contains('anonymous') || text.contains('signup'))
      return context.copy(
        hi: 'चेकआउट शुरू नहीं हो सका। कृपया सहायता से संपर्क करें।',
        en: 'Checkout could not start. Please contact support.',
      );
    if (text.contains('slot') && text.contains('full'))
      return context.copy(
        hi: 'यह डिलीवरी स्लॉट भर चुका है। दूसरी तारीख या स्लॉट चुनें।',
        en: 'This delivery slot is full. Choose another date or slot.',
      );
    if (text.contains('product unavailable') || text.contains('stock'))
      return context.copy(
        hi: 'चुना हुआ सामान अब उपलब्ध नहीं है। कार्ट दोबारा जाँचें।',
        en: 'A selected product is no longer available. Check your cart.',
      );
    if (text.contains('minimum order'))
      return context.copy(
        hi: 'इस क्षेत्र की न्यूनतम ऑर्डर राशि पूरी नहीं हुई।',
        en: 'The minimum order value for this area has not been reached.',
      );
    if (text.contains('delivery area'))
      return context.copy(
        hi: 'अभी इस क्षेत्र में डिलीवरी उपलब्ध नहीं है।',
        en: 'Delivery is currently unavailable in this area.',
      );
    if (text.contains('phone') || text.contains('customers_phone'))
      return context.copy(
        hi: 'यह मोबाइल नंबर पहले से दूसरे खाते पर उपयोग हो रहा है। मौजूदा खाते से साइन इन करें।',
        en: 'This mobile number is already used by another account. Sign in to that account.',
      );
    return context.copy(
      hi: 'ऑर्डर अभी नहीं हो सका। इंटरनेट जाँचें और दोबारा कोशिश करें।',
      en: 'The order could not be placed. Check your connection and try again.',
    );
  }

  static String _addressLabel(Map<String, dynamic> a) =>
      '${a['house_number'] ?? ''} ${a['street'] ?? ''}, ${a['locality'] ?? ''} – ${a['postal_code'] ?? ''}';
}

class _AddressFields extends StatelessWidget {
  const _AddressFields({
    required this.house,
    required this.street,
    required this.locality,
    required this.pin,
  });
  final TextEditingController house, street, locality, pin;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: house,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: context.copy(hi: 'मकान / फ्लैट *', en: 'House / flat *'),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: street,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: context.copy(hi: 'गली / पता *', en: 'Street / address *'),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: locality,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: context.copy(hi: 'इलाका *', en: 'Locality *'),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: pin,
        keyboardType: TextInputType.number,
        maxLength: 6,
        decoration: InputDecoration(
          labelText: context.copy(hi: 'पिन कोड *', en: 'PIN code *'),
          counterText: '',
        ),
      ),
    ],
  );
}
