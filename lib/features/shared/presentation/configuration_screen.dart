import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:flutter/material.dart';

class ConfigurationScreen extends StatelessWidget {
  const ConfigurationScreen({super.key, this.failed = false});
  final bool failed;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ErrorState(
      title: failed ? 'Supabase शुरू नहीं हो पाया' : 'ऐप सेटअप बाकी है',
      message: failed ? 'कनेक्शन की जानकारी जाँचें और ऐप फिर खोलें।' : 'SUPABASE_URL और SUPABASE_ANON_KEY जोड़ने के बाद ईमेल लॉग इन चालू होगा।',
    ),
  );
}
