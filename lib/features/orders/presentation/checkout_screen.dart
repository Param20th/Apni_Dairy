// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:apni_dairy/core/theme/app_colors.dart';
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
  String window = 'morning', payment = 'cash_on_delivery';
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
    final items = ref.watch(cartProvider).values;
    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: EmptyState(
          title: 'कार्ट खाली है',
          message: 'ऑर्डर करने से पहले सामान चुनें।',
          icon: Icons.shopping_bag_outlined,
          action: FilledButton(
            onPressed: () => context.go('/products'),
            child: const Text('सामान देखें'),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('ऑर्डर पक्का करें')),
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
                  'आपकी जानकारी',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: name,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'नाम *'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: mobile,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'मोबाइल नंबर *',
                    prefixText: '+91 ',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Delivery address',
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
                    decoration: const InputDecoration(
                      labelText: 'Saved address',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() {
                      addingAddress = true;
                      addressId = null;
                    }),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('नया पता जोड़ें'),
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
                                  '${slot['name_hi']} / ${slot['name_en']}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => window = value!),
                        decoration: const InputDecoration(
                          labelText: 'Delivery slot',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Delivery date',
                          ),
                          child: Text('${date.day}/${date.month}/${date.year}'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: payment,
                  items: const [
                    DropdownMenuItem(
                      value: 'cash_on_delivery',
                      child: Text('Cash on delivery'),
                    ),
                    DropdownMenuItem(value: 'upi', child: Text('Manual UPI')),
                  ],
                  onChanged: (value) => setState(() => payment = value!),
                  decoration: const InputDecoration(
                    labelText: 'Payment method',
                  ),
                ),
                if (payment == 'upi')
                  const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'Payment selected: UPI\nPayment verification pending',
                      style: TextStyle(color: AppColors.mutedText),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: note,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'नोट (optional)',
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
                        const Text('Product subtotal'),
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
                    submitting ? 'ऑर्डर भेजा जा रहा है…' : 'Place order',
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
    } on FormatException catch (e) {
      return _showError(e.message);
    }
    if (addressId == null) {
      if ([house, street, locality, pin].any((c) => c.text.trim().isEmpty))
        return _showError('पूरा delivery address और PIN code डालें।');
      if (!areas.any((area) => '${area['postal_code']}' == pin.text.trim()))
        return _showError(
          'अभी इस क्षेत्र में डिलीवरी उपलब्ध नहीं है।\nDelivery is currently unavailable in this area.',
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
        paymentMethod: payment,
        paymentPlan: 'pay_now',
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
          title: const Text('ऑर्डर मिल गया'),
          content: Text(
            'Order ID: $id${payment == 'upi' ? '\nUPI verification pending.' : ''}',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('ठीक है'),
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

  static String _friendlyError(Object? error) {
    final text = '$error'.toLowerCase();
    if (text.contains('anonymous') || text.contains('signup'))
      return 'Checkout शुरू नहीं हो सका। Anonymous sign-in को Supabase Auth settings में enable करें।';
    if (text.contains('slot') && text.contains('full'))
      return 'यह delivery slot भर चुका है। दूसरी तारीख या slot चुनें।';
    if (text.contains('product unavailable') || text.contains('stock'))
      return 'चुना हुआ सामान अब उपलब्ध नहीं है। Cart दोबारा जाँचें।';
    if (text.contains('minimum order'))
      return 'इस क्षेत्र की minimum order value पूरी नहीं हुई।';
    if (text.contains('delivery area'))
      return 'अभी इस क्षेत्र में डिलीवरी उपलब्ध नहीं है।';
    if (text.contains('phone') || text.contains('customers_phone'))
      return 'यह मोबाइल नंबर पहले से दूसरे account पर उपयोग हो रहा है। मौजूदा account से sign in करें।';
    return 'ऑर्डर अभी नहीं हो सका। इंटरनेट जाँचें और दोबारा कोशिश करें।';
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
        decoration: const InputDecoration(labelText: 'House / flat *'),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: street,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Street / address *'),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: locality,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Locality *'),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: pin,
        keyboardType: TextInputType.number,
        maxLength: 6,
        decoration: const InputDecoration(
          labelText: 'PIN code *',
          counterText: '',
        ),
      ),
    ],
  );
}
