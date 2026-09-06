// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/orders/data/checkout_repository.dart';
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
      appBar: AppBar(title: const Text('मेरे पते')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(repo),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('नया पता'),
      ),
      body: ResponsivePage(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: repo.addresses(),
          builder: (context, snapshot) {
            if (!snapshot.hasData)
              return snapshot.hasError
                  ? const ErrorState(
                      title: 'पते नहीं खुले',
                      message: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
                    )
                  : const LoadingState(label: 'पते लोड हो रहे हैं…');
            if (snapshot.data!.isEmpty)
              return const EmptyState(
                title: 'कोई saved address नहीं है',
                message: 'Checkout या यहाँ से अपना पहला पता जोड़ें।',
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
                          '${address['locality']} – ${address['postal_code']}${address['is_default'] == true ? '\nDefault address' : ''}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'edit') await _edit(repo, address);
                            if (action == 'default') {
                              await repo.setDefaultAddress('${address['id']}');
                              if (mounted) setState(() {});
                            }
                            if (action == 'delete') {
                              await repo.deleteAddress('${address['id']}');
                              if (mounted) setState(() {});
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                            if (address['is_default'] != true)
                              const PopupMenuItem(
                                value: 'default',
                                child: Text('Set default'),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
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
        title: Text(row == null ? 'नया पता' : 'पता बदलें'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: house,
                decoration: const InputDecoration(labelText: 'House / flat *'),
              ),
              TextField(
                controller: street,
                decoration: const InputDecoration(labelText: 'Street *'),
              ),
              TextField(
                controller: locality,
                decoration: const InputDecoration(labelText: 'Locality *'),
              ),
              TextField(
                controller: pin,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'PIN code *'),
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
        if (mounted) setState(() {});
      } catch (_) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Address could not be saved.'),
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
