import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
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
            SnackBar(
              content: Text(
                context.copy(
                  hi: 'पुष्टि लिंक आपके ईमेल पर भेजा गया है। लिंक खोलकर फिर लॉग इन करें।',
                  en: 'A confirmation link was sent to your email. Open it, then sign in.',
                ),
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
        setState(
          () => _error = context.copy(
            hi: 'लॉग इन नहीं हो सका। दोबारा कोशिश करें।',
            en: 'Could not sign in. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _messageFor(AuthException error) {
    return switch (error.code) {
      'invalid_credentials' => context.copy(
        hi: 'ईमेल या पासवर्ड सही नहीं है।',
        en: 'Email or password is incorrect.',
      ),
      'email_not_confirmed' => context.copy(
        hi: 'पहले अपने ईमेल में भेजा गया पुष्टि लिंक खोलें।',
        en: 'Open the confirmation link sent to your email first.',
      ),
      'user_already_exists' => context.copy(
        hi: 'इस ईमेल का खाता पहले से बना हुआ है।',
        en: 'An account already exists for this email.',
      ),
      'over_email_send_rate_limit' => context.copy(
        hi: 'बहुत जल्दी कई प्रयास हुए हैं। कृपया थोड़ी देर बाद कोशिश करें।',
        en: 'Too many attempts. Please try again later.',
      ),
      _ =>
        _createAccount
            ? context.copy(
                hi: 'खाता नहीं बन सका। कृपया दोबारा कोशिश करें।',
                en: 'Could not create your account. Please try again.',
              )
            : context.copy(
                hi: 'लॉग इन नहीं हो सका। कृपया दोबारा कोशिश करें।',
                en: 'Could not sign in. Please try again.',
              ),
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
              _createAccount
                  ? context.copy(
                      hi: 'अपना खाता बनाएँ',
                      en: 'Create your account',
                    )
                  : context.copy(
                      hi: 'ईमेल से लॉग इन करें',
                      en: 'Sign in with email',
                    ),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _createAccount
                  ? context.copy(
                      hi: 'अपनी डेयरी सेवाएँ शुरू करने के लिए ईमेल और पासवर्ड डालें।',
                      en: 'Enter your email and password to start using the service.',
                    )
                  : context.copy(
                      hi: 'अपने खाते में सुरक्षित रूप से प्रवेश करें।',
                      en: 'Sign in securely to your account.',
                    ),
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
              decoration: InputDecoration(
                labelText: context.copy(hi: 'ईमेल पता', en: 'Email address'),
                hintText: 'name@example.com',
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                    ? null
                    : context.copy(
                        hi: 'सही ईमेल पता डालें',
                        en: 'Enter a valid email address',
                      );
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
                labelText: context.copy(hi: 'पासवर्ड', en: 'Password'),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? context.copy(hi: 'पासवर्ड दिखाएँ', en: 'Show password')
                      : context.copy(hi: 'पासवर्ड छिपाएँ', en: 'Hide password'),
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
                  ? context.copy(
                      hi: 'कम से कम 8 अक्षरों का पासवर्ड डालें',
                      en: 'Enter at least 8 characters',
                    )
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
                decoration: InputDecoration(
                  labelText: context.copy(
                    hi: 'पासवर्ड दोबारा डालें',
                    en: 'Confirm password',
                  ),
                ),
                validator: (value) => value != _passwordController.text
                    ? context.copy(
                        hi: 'दोनों पासवर्ड एक जैसे होने चाहिए',
                        en: 'Passwords must match',
                      )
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
                  : Text(
                      _createAccount
                          ? context.copy(hi: 'खाता बनाएँ', en: 'Create account')
                          : context.copy(hi: 'लॉग इन करें', en: 'Sign in'),
                    ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _loading ? null : _switchMode,
              child: Text(
                _createAccount
                    ? context.copy(
                        hi: 'पहले से खाता है? लॉग इन करें',
                        en: 'Already have an account? Sign in',
                      )
                    : context.copy(
                        hi: 'नया खाता बनाएँ',
                        en: 'Create a new account',
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
