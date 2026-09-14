import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/features/support/application/support_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsAppSupportButton extends ConsumerWidget {
  const WhatsAppSupportButton({super.key, this.productName});

  final String? productName;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _open(context, ref),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        tooltip: context.copy(hi: 'WhatsApp सहायता', en: 'WhatsApp support'),
        icon: const FaIcon(FontAwesomeIcons.whatsapp),
        label: const Text('WhatsApp'),
      );

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final isEnglish = context.isEnglish;
    try {
      final contact = await ref.read(businessContactProvider.future);
      final message = isEnglish
          ? productName == null
                ? 'Hello, I need help with Apni Dukaan.'
                : 'Hello, I need help with $productName.'
          : productName == null
          ? 'नमस्ते, मुझे Apni Dukaan के बारे में सहायता चाहिए।'
          : 'नमस्ते, मुझे $productName के बारे में सहायता चाहिए।';
      final uri = Uri.https('wa.me', '/${contact.whatsappNumber}', {
        'text': message,
      });
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) throw StateError('WhatsApp did not open.');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.copy(
              hi: 'WhatsApp नहीं खुल सका। कृपया दोबारा कोशिश करें।',
              en: 'WhatsApp could not open. Please try again.',
            ),
          ),
        ),
      );
    }
  }
}
