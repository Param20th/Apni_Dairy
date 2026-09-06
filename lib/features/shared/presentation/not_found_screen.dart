import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ErrorState(
      title: 'यह पेज नहीं मिला',
      message: 'लिंक सही नहीं है। घर वापस जाएँ।',
      retryLabel: 'घर जाएँ',
      onRetry: () => context.go('/home'),
    ),
  );
}
