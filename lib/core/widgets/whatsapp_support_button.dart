import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsAppSupportButton extends StatelessWidget {
  const WhatsAppSupportButton({super.key, this.productName});

  final String? productName;

  static const _phone = '919917597972';

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    heroTag: null,
    onPressed: () => _open(context),
    backgroundColor: AppColors.primaryGreen,
    foregroundColor: Colors.white,
    tooltip: 'WhatsApp सहायता',
    icon: const FaIcon(FontAwesomeIcons.whatsapp),
    label: const Text('WhatsApp'),
  );

  Future<void> _open(BuildContext context) async {
    final message = productName == null
        ? 'नमस्ते, मुझे Apni Dukaan के बारे में सहायता चाहिए।'
        : 'नमस्ते, मुझे $productName के बारे में सहायता चाहिए।';
    final uri = Uri.https('wa.me', '/$_phone', {'text': message});
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp नहीं खुल सका। कृपया दोबारा कोशिश करें।'),
        ),
      );
    }
  }
}
