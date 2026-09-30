import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/support/application/support_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportScreen extends ConsumerWidget {
  const HelpSupportScreen({super.key, this.orderId});
  final String? orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contact = ref.watch(businessContactProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.copy(hi: 'मदद और सहायता', en: 'Help & support')),
      ),
      body: contact.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'सहायता जानकारी लोड हो रही है…',
            en: 'Loading support details…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'संपर्क जानकारी उपलब्ध नहीं है',
            en: 'Contact details unavailable',
          ),
          message: context.copy(
            hi: 'कृपया थोड़ी देर बाद दोबारा कोशिश करें।',
            en: 'Please try again shortly.',
          ),
          onRetry: () => ref.invalidate(businessContactProvider),
        ),
        data: (value) => ResponsivePage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: AppColors.lightGreen,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        context.copy(
                          hi: 'ऑर्डर, भुगतान, डिलीवरी या नियमित सेवा में मदद पाएँ।',
                          en: 'Get help with orders, payments, delivery or recurring service.',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _call(value.dialNumber),
                            icon: const Icon(Icons.call_outlined),
                            label: Text(
                              context.copy(hi: 'कॉल करें', en: 'Call'),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _whatsapp(value.whatsappNumber, orderId),
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('WhatsApp'),
                          ),
                          OutlinedButton.icon(
                            onPressed: value.email.isEmpty
                                ? null
                                : () => _email(value.email),
                            icon: const Icon(Icons.email_outlined),
                            label: const Text('Email'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        value.phone,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (value.email.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          value.email,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                context.copy(hi: 'सामान्य मदद', en: 'Common help'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              _Faq(
                title: context.copy(hi: 'ऑर्डर की समस्या', en: 'Order issue'),
                body: context.copy(
                  hi: 'मेरे ऑर्डर में ऑर्डर खोलें, विवरण जाँचें और सहायता बटन से संपर्क करें।',
                  en: 'Open the order in My Orders, inspect its details, then use the support action.',
                ),
              ),
              _Faq(
                title: context.copy(hi: 'भुगतान सहायता', en: 'Payment help'),
                body: context.copy(
                  hi: 'UPI भुगतान मैन्युअल जाँच तक लंबित रहता है। भुगतान की पुष्टि सहायता टीम से करें।',
                  en: 'UPI remains pending until manual verification. Contact support to verify a payment.',
                ),
              ),
              _Faq(
                title: context.copy(hi: 'डिलीवरी सहायता', en: 'Delivery help'),
                body: context.copy(
                  hi: 'ऑर्डर प्रगति में कन्फर्म, तैयारी और डिलीवरी की स्थिति देखें। यह GPS ट्रैकिंग नहीं है।',
                  en: 'Use Order progress for confirmation, preparation and delivery stages. This is not GPS tracking.',
                ),
              ),
              _Faq(
                title: context.copy(
                  hi: 'नियमित डिलीवरी',
                  en: 'Recurring delivery',
                ),
                body: context.copy(
                  hi: 'नियमित दूध स्क्रीन से सेवा रोकें, फिर शुरू करें, अगली डिलीवरी छोड़ें या रद्द करें।',
                  en: 'Pause, resume, skip the next delivery or cancel from Recurring milk.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _call(String phone) =>
      launchUrl(Uri(scheme: 'tel', path: phone));

  Future<void> _email(String email) =>
      launchUrl(Uri(scheme: 'mailto', path: email));

  Future<void> _whatsapp(String phone, String? orderId) {
    final message = orderId == null
        ? 'Hello, I need help with Apani Dairy.'
        : 'Hello, I need help with order #${orderId.substring(0, 8).toUpperCase()}.';
    return launchUrl(
      Uri.https('wa.me', '/$phone', {'text': message}),
      mode: LaunchMode.externalApplication,
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      leading: const Icon(Icons.help_outline, color: AppColors.primaryGreen),
      title: Text(title),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(body),
        ),
      ],
    ),
  );
}
