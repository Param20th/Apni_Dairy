// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/orders/data/checkout_repository.dart';
import 'package:apni_dairy/features/home/application/storefront_config_provider.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AddressesScreen extends ConsumerStatefulWidget {
  const AddressesScreen({super.key});
  @override
  ConsumerState<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends ConsumerState<AddressesScreen> {
  @override
  Widget build(BuildContext context) {
    final repo = CheckoutRepository(
      ref.watch(supabaseBootstrapProvider).client!,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.copy(hi: 'मेरे पते', en: 'My addresses')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(repo),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(context.copy(hi: 'नया पता', en: 'New address')),
      ),
      body: ResponsivePage(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: repo.addresses(),
          builder: (context, snapshot) {
            if (!snapshot.hasData)
              return snapshot.hasError
                  ? ErrorState(
                      title: context.copy(
                        hi: 'पते नहीं खुले',
                        en: 'Addresses could not open',
                      ),
                      message: context.copy(
                        hi: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
                        en: 'Check your connection and try again.',
                      ),
                    )
                  : LoadingState(
                      label: context.copy(
                        hi: 'पते लोड हो रहे हैं…',
                        en: 'Loading addresses…',
                      ),
                    );
            if (snapshot.data!.isEmpty)
              return EmptyState(
                title: context.copy(
                  hi: 'कोई पता सेव नहीं है',
                  en: 'No saved address',
                ),
                message: context.copy(
                  hi: 'चेकआउट या यहाँ से अपना पहला पता जोड़ें।',
                  en: 'Add your first address here or during checkout.',
                ),
                icon: Icons.location_on_outlined,
              );
            return Column(
              children: snapshot.data!
                  .map(
                    (address) => Card(
                      child: ListTile(
                        leading: Icon(
                          address['is_default'] == true
                              ? Icons.home
                              : Icons.location_on_outlined,
                          color: AppColors.primaryGreen,
                        ),
                        title: Text(
                          '${address['house_number'] ?? ''} ${address['street']}',
                        ),
                        subtitle: Text(
                          '${address['locality']} – ${address['postal_code']}${address['is_default'] == true ? '\n${context.copy(hi: 'डिफ़ॉल्ट पता', en: 'Default address')}' : ''}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'edit') await _edit(repo, address);
                            if (action == 'default') {
                              await repo.setDefaultAddress('${address['id']}');
                              ref.invalidate(defaultAddressProvider);
                              if (mounted) setState(() {});
                            }
                            if (action == 'delete') {
                              await repo.deleteAddress('${address['id']}');
                              ref.invalidate(defaultAddressProvider);
                              if (mounted) setState(() {});
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(
                                context.copy(hi: 'बदलें', en: 'Edit'),
                              ),
                            ),
                            if (address['is_default'] != true)
                              PopupMenuItem(
                                value: 'default',
                                child: Text(
                                  context.copy(
                                    hi: 'डिफ़ॉल्ट बनाएँ',
                                    en: 'Set default',
                                  ),
                                ),
                              ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                context.copy(hi: 'हटाएँ', en: 'Delete'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ),
    );
  }

  Future<void> _edit(
    CheckoutRepository repo, [
    Map<String, dynamic>? row,
  ]) async {
    final house = TextEditingController(text: '${row?['house_number'] ?? ''}');
    final street = TextEditingController(text: '${row?['street'] ?? ''}');
    final locality = TextEditingController(text: '${row?['locality'] ?? ''}');
    final pin = TextEditingController(text: '${row?['postal_code'] ?? ''}');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
          row == null
              ? context.copy(hi: 'नया पता', en: 'New address')
              : context.copy(hi: 'पता बदलें', en: 'Edit address'),
        ),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: house,
                decoration: InputDecoration(
                  labelText: context.copy(
                    hi: 'मकान / फ्लैट *',
                    en: 'House / flat *',
                  ),
                ),
              ),
              TextField(
                controller: street,
                decoration: InputDecoration(
                  labelText: context.copy(hi: 'गली / सड़क *', en: 'Street *'),
                ),
              ),
              TextField(
                controller: locality,
                decoration: InputDecoration(
                  labelText: context.copy(hi: 'इलाका *', en: 'Locality *'),
                ),
              ),
              TextField(
                controller: pin,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: context.copy(hi: 'पिन कोड *', en: 'PIN code *'),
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
    );
    if (saved == true &&
        [house, street, locality, pin].every((c) => c.text.trim().isNotEmpty) &&
        RegExp(r'^\d{6}$').hasMatch(pin.text.trim())) {
      try {
        await repo.saveAddress(
          id: row?['id'] as String?,
          house: house.text.trim(),
          street: street.text.trim(),
          locality: locality.text.trim(),
          postalCode: pin.text.trim(),
        );
        ref.invalidate(defaultAddressProvider);
        if (mounted) setState(() {});
      } catch (_) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.copy(
                  hi: 'पता सेव नहीं हो सका।',
                  en: 'Address could not be saved.',
                ),
              ),
              backgroundColor: AppColors.error,
            ),
          );
      }
    }
    for (final c in [house, street, locality, pin]) {
      c.dispose();
    }
  }
}
