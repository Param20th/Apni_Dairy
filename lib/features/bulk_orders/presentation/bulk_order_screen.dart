import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/bulk_orders/data/bulk_order_repository.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

class BulkOrderScreen extends ConsumerStatefulWidget {
  const BulkOrderScreen({super.key});
  @override
  ConsumerState<BulkOrderScreen> createState() => _BulkOrderScreenState();
}

class _BulkOrderScreenState extends ConsumerState<BulkOrderScreen> {
  final formKey = GlobalKey<FormState>();
  final details = TextEditingController();
  final quantity = TextEditingController();
  final name = TextEditingController();
  final phone = TextEditingController();
  final notes = TextEditingController();
  DateTime requiredDate = DateTime.now().add(const Duration(days: 2));
  String channel = 'whatsapp';
  String requestId = const Uuid().v4();
  bool submitting = false;

  @override
  void dispose() {
    for (final controller in [details, quantity, name, phone, notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        context.copy(hi: 'बल्क ऑर्डर पूछताछ', en: 'Bulk order enquiry'),
      ),
    ),
    body: ResponsivePage(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.copy(
                hi: 'पार्टी, कार्यक्रम या बड़ी ज़रूरत के लिए विवरण भेजें। दुकान आपकी पूछताछ की पुष्टि करेगी।',
                en: 'Send details for an event or large requirement. The store will confirm your enquiry.',
              ),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: details,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: context.copy(
                  hi: 'उत्पाद और ज़रूरत *',
                  en: 'Products and requirement *',
                ),
              ),
              validator: _required,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: quantity,
              decoration: InputDecoration(
                labelText: context.copy(
                  hi: 'अनुमानित मात्रा *',
                  en: 'Estimated quantity *',
                ),
              ),
              validator: _required,
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.copy(hi: 'ज़रूरत की तारीख', en: 'Required date'),
              ),
              subtitle: Text(
                '${requiredDate.day}/${requiredDate.month}/${requiredDate.year}',
              ),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: _pickDate,
            ),
            TextFormField(
              controller: name,
              decoration: InputDecoration(
                labelText: context.copy(
                  hi: 'संपर्क नाम *',
                  en: 'Contact name *',
                ),
              ),
              validator: _required,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: context.copy(
                  hi: 'मोबाइल नंबर *',
                  en: 'Mobile number *',
                ),
              ),
              validator: (value) =>
                  RegExp(r'^[6-9][0-9]{9}$')
                      .hasMatch((value ?? '').replaceAll(RegExp(r'\D'), ''))
                  ? null
                  : context.copy(
                      hi: 'सही 10 अंकों का नंबर डालें',
                      en: 'Enter a valid 10-digit number',
                    ),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: channel,
              decoration: InputDecoration(
                labelText: context.copy(
                  hi: 'संपर्क का तरीका',
                  en: 'Preferred contact',
                ),
              ),
              items: [
                DropdownMenuItem(
                  value: 'whatsapp',
                  child: Text(context.copy(hi: 'WhatsApp', en: 'WhatsApp')),
                ),
                DropdownMenuItem(
                  value: 'phone',
                  child: Text(context.copy(hi: 'फोन', en: 'Phone')),
                ),
                DropdownMenuItem(
                  value: 'callback',
                  child: Text(context.copy(hi: 'कॉल बैक', en: 'Callback')),
                ),
              ],
              onChanged: (value) => setState(() => channel = value!),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: notes,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: context.copy(
                  hi: 'अतिरिक्त जानकारी',
                  en: 'Additional notes',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: submitting ? null : _submit,
              icon: submitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(
                submitting
                    ? context.copy(hi: 'भेजा जा रहा है…', en: 'Submitting…')
                    : context.copy(hi: 'पूछताछ भेजें', en: 'Submit enquiry'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  String? _required(String? value) => value?.trim().isNotEmpty == true
      ? null
      : context.copy(hi: 'यह जानकारी ज़रूरी है', en: 'This field is required');

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: requiredDate,
    );
    if (selected != null) setState(() => requiredDate = selected);
  }

  Future<void> _submit() async {
    if (formKey.currentState?.validate() != true) return;
    setState(() => submitting = true);
    try {
      await BulkOrderRepository(ref.read(supabaseBootstrapProvider).client!)
          .submit(
            details: details.text,
            quantity: quantity.text,
            requiredDate: requiredDate,
            contactName: name.text,
            contactPhone: phone.text.replaceAll(RegExp(r'\D'), ''),
            contactChannel: channel,
            notes: notes.text,
            requestId: requestId,
          );
      requestId = const Uuid().v4();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.copy(
                hi: 'पूछताछ भेज दी गई है। दुकान आपसे संपर्क करेगी।',
                en: 'Enquiry submitted. The store will contact you.',
              ),
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(
              context.copy(
                hi: 'पूछताछ नहीं भेजी जा सकी। दोबारा कोशिश करें।',
                en: 'Enquiry could not be submitted. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }
}
