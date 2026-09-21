import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/apni_brand_logo.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/auth/application/auth_providers.dart';
import 'package:apni_dairy/features/auth/data/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum _AuthMode { login, register }

class MobilePinAuthScreen extends ConsumerStatefulWidget {
  const MobilePinAuthScreen({super.key});

  @override
  ConsumerState<MobilePinAuthScreen> createState() =>
      _MobilePinAuthScreenState();
}

class _MobilePinAuthScreenState extends ConsumerState<MobilePinAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  _AuthMode _mode = _AuthMode.login;
  bool _loading = false;
  bool _obscurePin = true;
  bool _legacyAccountDetected = false;
  String? _error;

  bool get _registering => _mode == _AuthMode.register;

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _selectMode(_AuthMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _error = null;
      _legacyAccountDetected = false;
      _pinController.clear();
      _confirmPinController.clear();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _legacyAccountDetected = false;
    });
    try {
      final repository = ref.read(authRepositoryProvider)!;
      if (_registering) {
        await repository.registerWithPin(
          phone: _phoneController.text,
          pin: _pinController.text,
        );
      } else {
        await repository.signInWithPin(
          phone: _phoneController.text,
          pin: _pinController.text,
        );
      }
      if (mounted) context.go('/home');
    } on CustomerAuthException catch (error) {
      if (mounted) {
        setState(() {
          _error = _messageFor(error.code);
          _legacyAccountDetected = error.code == 'legacy_account';
        });
      }
    } on FormatException {
      if (mounted) setState(() => _error = _invalidPhoneMessage);
    } catch (_) {
      if (mounted) setState(() => _error = _serviceUnavailableMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _invalidPhoneMessage => context.copy(
    hi: 'सही 10 अंकों का भारतीय मोबाइल नंबर डालें।',
    en: 'Enter a valid 10-digit Indian mobile number.',
  );

  String get _serviceUnavailableMessage => context.copy(
    hi: 'अभी लॉग इन नहीं हो सका। थोड़ी देर बाद दोबारा कोशिश करें।',
    en: 'Could not sign in right now. Please try again shortly.',
  );

  String _messageFor(String code) => switch (code) {
    'duplicate_phone' => context.copy(
      hi: 'इस मोबाइल नंबर से खाता पहले से मौजूद है। लॉग इन करें।',
      en: 'An account already exists for this mobile number. Please sign in.',
    ),
    'legacy_account' => context.copy(
      hi: 'यह मोबाइल नंबर पुराने खाते से जुड़ा है। पहले पुराने खाते को PIN से जोड़ें।',
      en: 'This mobile number belongs to an older account. Link it to a PIN first.',
    ),
    'invalid_credentials' => context.copy(
      hi: 'मोबाइल नंबर या PIN सही नहीं है।',
      en: 'The mobile number or PIN is incorrect.',
    ),
    'temporarily_locked' => context.copy(
      hi: 'बहुत अधिक प्रयास हुए हैं। लगभग 15 मिनट बाद दोबारा कोशिश करें।',
      en: 'Too many attempts. Please try again in about 15 minutes.',
    ),
    'invalid_input' =>
      _registering
          ? context.copy(
              hi: 'मोबाइल नंबर और 4 अंकों का PIN जाँचें।',
              en: 'Check the mobile number and 4-digit PIN.',
            )
          : context.copy(
              hi: 'मोबाइल नंबर या PIN सही नहीं है।',
              en: 'The mobile number or PIN is incorrect.',
            ),
    _ => _serviceUnavailableMessage,
  };

  Future<void> _openLegacyMigration() async {
    final migrated = await showDialog<bool>(
      context: context,
      builder: (_) => const _LegacyMigrationDialog(),
    );
    if (migrated == true && mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ResponsivePage(
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: ApniBrandLogo(size: 170)),
              const SizedBox(height: AppSpacing.lg),
              Text(
                context.copy(
                  hi: 'अपने मोबाइल नंबर से आगे बढ़ें',
                  en: 'Continue with your mobile number',
                ),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.copy(
                  hi: 'खाता बनाने या लॉग इन करने के लिए केवल मोबाइल नंबर और 4 अंकों का PIN चाहिए।',
                  en: 'Use only your mobile number and a 4-digit PIN to create or access your account.',
                ),
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.mutedText),
              ),
              const SizedBox(height: AppSpacing.lg),
              LayoutBuilder(
                builder: (context, constraints) {
                  final login = _modeButton(
                    mode: _AuthMode.login,
                    label: context.copy(hi: 'लॉग इन करें', en: 'Sign in'),
                    icon: Icons.login_rounded,
                  );
                  final register = _modeButton(
                    mode: _AuthMode.register,
                    label: context.copy(
                      hi: 'नया खाता बनाएँ',
                      en: 'Create account',
                    ),
                    icon: Icons.person_add_alt_1_rounded,
                  );
                  if (constraints.maxWidth < 520) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        login,
                        const SizedBox(height: AppSpacing.sm),
                        register,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: login),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: register),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _phoneController,
                autofocus: true,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: InputDecoration(
                  labelText: context.copy(
                    hi: 'मोबाइल नंबर',
                    en: 'Mobile number',
                  ),
                  hintText: '98765 43210',
                  prefixText: '+91  ',
                  helperText: context.copy(
                    hi: '10 अंकों का भारतीय मोबाइल नंबर',
                    en: '10-digit Indian mobile number',
                  ),
                ),
                validator: (value) {
                  try {
                    AuthRepository.normalizeIndianMobile(value ?? '');
                    return null;
                  } on FormatException {
                    return _invalidPhoneMessage;
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _PinField(
                controller: _pinController,
                obscure: _obscurePin,
                label: _registering
                    ? context.copy(
                        hi: 'अपना 4 अंकों का PIN बनाएँ',
                        en: 'Create a 4-digit PIN',
                      )
                    : context.copy(hi: '4 अंकों का PIN', en: '4-digit PIN'),
                textInputAction: _registering
                    ? TextInputAction.next
                    : TextInputAction.done,
                onToggleVisibility: () =>
                    setState(() => _obscurePin = !_obscurePin),
                onSubmitted: (_) {
                  if (!_registering && !_loading) _submit();
                },
              ),
              if (_registering) ...[
                const SizedBox(height: AppSpacing.md),
                _PinField(
                  controller: _confirmPinController,
                  obscure: _obscurePin,
                  label: context.copy(
                    hi: 'PIN दोबारा डालें',
                    en: 'Confirm PIN',
                  ),
                  textInputAction: TextInputAction.done,
                  onToggleVisibility: () =>
                      setState(() => _obscurePin = !_obscurePin),
                  validator: (value) => value != _pinController.text
                      ? context.copy(
                          hi: 'दोनों PIN एक जैसे होने चाहिए।',
                          en: 'Both PINs must match.',
                        )
                      : null,
                  onSubmitted: (_) {
                    if (!_loading) _submit();
                  },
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
              if (_legacyAccountDetected) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _loading ? null : _openLegacyMigration,
                  icon: const Icon(Icons.link_rounded),
                  label: Text(
                    context.copy(
                      hi: 'पुराने खाते को PIN से जोड़ें',
                      en: 'Link old account to a PIN',
                    ),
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
                        _registering
                            ? context.copy(
                                hi: 'खाता बनाएँ',
                                en: 'Create account',
                              )
                            : context.copy(hi: 'लॉग इन करें', en: 'Sign in'),
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: _loading ? null : _openLegacyMigration,
                child: Text(
                  context.copy(
                    hi: 'पुराना ईमेल खाता है? एक बार PIN से जोड़ें',
                    en: 'Have an older email account? Link it to a PIN once',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _modeButton({
    required _AuthMode mode,
    required String label,
    required IconData icon,
  }) {
    final selected = _mode == mode;
    return OutlinedButton.icon(
      onPressed: _loading ? null : () => _selectMode(mode),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: selected ? AppColors.lightGreen : Colors.white,
        foregroundColor: AppColors.primaryGreen,
        side: BorderSide(
          color: selected ? AppColors.primaryGreen : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class _PinField extends StatelessWidget {
  const _PinField({
    required this.controller,
    required this.obscure,
    required this.label,
    required this.textInputAction,
    required this.onToggleVisibility,
    this.validator,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool obscure;
  final String label;
  final TextInputAction textInputAction;
  final VoidCallback onToggleVisibility;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    obscureText: obscure,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ],
    textInputAction: textInputAction,
    autofillHints: const [AutofillHints.password],
    onFieldSubmitted: onSubmitted,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: IconButton(
        tooltip: obscure
            ? context.copy(hi: 'PIN दिखाएँ', en: 'Show PIN')
            : context.copy(hi: 'PIN छिपाएँ', en: 'Hide PIN'),
        onPressed: onToggleVisibility,
        icon: Icon(
          obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    ),
    validator: (value) {
      if (!RegExp(r'^[0-9]{4}$').hasMatch(value ?? '')) {
        return context.copy(
          hi: 'PIN में ठीक 4 अंक होने चाहिए।',
          en: 'PIN must contain exactly 4 digits.',
        );
      }
      return validator?.call(value);
    },
  );
}

class _LegacyMigrationDialog extends ConsumerStatefulWidget {
  const _LegacyMigrationDialog();

  @override
  ConsumerState<_LegacyMigrationDialog> createState() =>
      _LegacyMigrationDialogState();
}

class _LegacyMigrationDialogState
    extends ConsumerState<_LegacyMigrationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _pin = TextEditingController();
  final _confirmPin = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _pin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)!
          .migrateLegacyAccount(
            phone: _phone.text,
            pin: _pin.text,
            email: _email.text,
            password: _password.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on CustomerAuthException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.code == 'already_enrolled'
              ? context.copy(
                  hi: 'इस खाते का PIN पहले से बना है। मोबाइल नंबर से लॉग इन करें।',
                  en: 'This account already has a PIN. Sign in with the mobile number.',
                )
              : context.copy(
                  hi: 'पुराना खाता सत्यापित नहीं हो सका। जानकारी जाँचें।',
                  en: 'Could not verify the old account. Check the details.',
                );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = context.copy(
            hi: 'खाता अभी जोड़ा नहीं जा सका। दोबारा कोशिश करें।',
            en: 'Could not link the account right now. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      context.copy(
        hi: 'पुराना खाता PIN से जोड़ें',
        en: 'Link older account to PIN',
      ),
    ),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.copy(
                  hi: 'यह केवल पुराने ईमेल खाते को एक बार सत्यापित करने के लिए है। आगे से मोबाइल नंबर और PIN का उपयोग होगा।',
                  en: 'This verifies an older email account once. Future sign-ins use only mobile number and PIN.',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: InputDecoration(
                  labelText: context.copy(
                    hi: 'मोबाइल नंबर',
                    en: 'Mobile number',
                  ),
                  prefixText: '+91  ',
                ),
                validator: (value) {
                  try {
                    AuthRepository.normalizeIndianMobile(value ?? '');
                    return null;
                  } on FormatException {
                    return context.copy(
                      hi: 'सही 10 अंकों का नंबर डालें।',
                      en: 'Enter a valid 10-digit number.',
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: context.copy(
                    hi: 'पुराना ईमेल पता',
                    en: 'Previous email address',
                  ),
                ),
                validator: (value) =>
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch(value?.trim() ?? '')
                    ? null
                    : context.copy(
                        hi: 'सही ईमेल डालें।',
                        en: 'Enter a valid email.',
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.copy(
                    hi: 'पुराना पासवर्ड',
                    en: 'Previous password',
                  ),
                ),
                validator: (value) => (value?.isEmpty ?? true)
                    ? context.copy(
                        hi: 'पुराना पासवर्ड डालें।',
                        en: 'Enter the previous password.',
                      )
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              _PinField(
                controller: _pin,
                obscure: _obscure,
                label: context.copy(
                  hi: 'नया 4 अंकों का PIN',
                  en: 'New 4-digit PIN',
                ),
                textInputAction: TextInputAction.next,
                onToggleVisibility: () => setState(() => _obscure = !_obscure),
              ),
              const SizedBox(height: AppSpacing.sm),
              _PinField(
                controller: _confirmPin,
                obscure: _obscure,
                label: context.copy(hi: 'PIN दोबारा डालें', en: 'Confirm PIN'),
                textInputAction: TextInputAction.done,
                onToggleVisibility: () => setState(() => _obscure = !_obscure),
                validator: (value) => value == _pin.text
                    ? null
                    : context.copy(
                        hi: 'दोनों PIN एक जैसे होने चाहिए।',
                        en: 'Both PINs must match.',
                      ),
              ),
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
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _loading ? null : () => Navigator.of(context).pop(false),
        child: Text(context.copy(hi: 'रद्द करें', en: 'Cancel')),
      ),
      FilledButton(
        onPressed: _loading ? null : _submit,
        child: _loading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(context.copy(hi: 'खाता जोड़ें', en: 'Link account')),
      ),
    ],
  );
}
