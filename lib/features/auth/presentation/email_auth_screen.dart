import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/apni_brand_logo.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/auth/application/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EmailAuthScreen extends ConsumerStatefulWidget {
  const EmailAuthScreen({super.key});

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _createAccount = false;
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repository = ref.read(authRepositoryProvider)!;
      final email = _emailController.text.trim().toLowerCase();
      if (_createAccount) {
        final signedIn = await repository.signUpWithEmail(
          email: email,
          password: _passwordController.text,
        );
        if (!mounted) return;
        if (signedIn) {
          context.go('/home');
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'पुष्टि लिंक आपके ईमेल पर भेजा गया है। लिंक खोलकर फिर लॉग इन करें।',
              ),
            ),
          );
          setState(() => _createAccount = false);
        }
      } else {
        await repository.signInWithEmail(
          email: email,
          password: _passwordController.text,
        );
        if (mounted) context.go('/home');
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = _messageFor(error));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'लॉग इन नहीं हो सका। दोबारा कोशिश करें।');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _messageFor(AuthException error) {
    return switch (error.code) {
      'invalid_credentials' => 'ईमेल या पासवर्ड सही नहीं है।',
      'email_not_confirmed' => 'पहले अपने ईमेल में भेजा गया पुष्टि लिंक खोलें।',
      'user_already_exists' => 'इस ईमेल का खाता पहले से बना हुआ है।',
      'over_email_send_rate_limit' =>
        'बहुत जल्दी कई प्रयास हुए हैं। कृपया थोड़ी देर बाद कोशिश करें।',
      _ =>
        _createAccount
            ? 'खाता नहीं बन सका। कृपया दोबारा कोशिश करें।'
            : 'लॉग इन नहीं हो सका। कृपया दोबारा कोशिश करें।',
    };
  }

  void _switchMode() {
    setState(() {
      _createAccount = !_createAccount;
      _error = null;
      _confirmPasswordController.clear();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ResponsivePage(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: ApniBrandLogo(size: 180)),
            const SizedBox(height: AppSpacing.lg),
            Text(
              _createAccount ? 'अपना खाता बनाएँ' : 'ईमेल से लॉग इन करें',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _createAccount
                  ? 'अपनी डेयरी सेवाएँ शुरू करने के लिए ईमेल और पासवर्ड डालें।'
                  : 'अपने खाते में सुरक्षित रूप से प्रवेश करें।',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.mutedText),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _emailController,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'ईमेल पता',
                hintText: 'name@example.com',
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                    ? null
                    : 'सही ईमेल पता डालें';
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              autofillHints: [
                _createAccount
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              textInputAction: _createAccount
                  ? TextInputAction.next
                  : TextInputAction.done,
              onFieldSubmitted: (_) {
                if (!_createAccount && !_loading) _submit();
              },
              decoration: InputDecoration(
                labelText: 'पासवर्ड',
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'पासवर्ड दिखाएँ'
                      : 'पासवर्ड छिपाएँ',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => (value?.length ?? 0) < 8
                  ? 'कम से कम 8 अक्षरों का पासवर्ड डालें'
                  : null,
            ),
            if (_createAccount) ...[
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscurePassword,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!_loading) _submit();
                },
                decoration: const InputDecoration(
                  labelText: 'पासवर्ड दोबारा डालें',
                ),
                validator: (value) => value != _passwordController.text
                    ? 'दोनों पासवर्ड एक जैसे होने चाहिए'
                    : null,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_createAccount ? 'खाता बनाएँ' : 'लॉग इन करें'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _loading ? null : _switchMode,
              child: Text(
                _createAccount
                    ? 'पहले से खाता है? लॉग इन करें'
                    : 'नया खाता बनाएँ',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
