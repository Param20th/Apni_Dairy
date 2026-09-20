import 'package:apni_dairy/core/localization/locale_controller.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/auth/application/auth_providers.dart';
import 'package:apni_dairy/features/auth/data/auth_repository.dart';
import 'package:apni_dairy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  late Future<CustomerProfileIdentity> _identity;
  late Future<bool> _pinStatus;

  @override
  void initState() {
    super.initState();
    final repository = ref.read(authRepositoryProvider)!;
    _identity = repository.fetchProfileIdentity();
    _pinStatus = repository.isPinEnrolled();
  }

  Future<void> _openPinDialog(bool enrolled) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _PinManagementDialog(enrolled: enrolled),
    );
    if (changed == true && mounted) {
      setState(() => _pinStatus = Future.value(true));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.copy(
              hi: enrolled
                  ? 'PIN सफलतापूर्वक बदल गया।'
                  : 'PIN सफलतापूर्वक बन गया।',
              en: enrolled
                  ? 'PIN changed successfully.'
                  : 'PIN created successfully.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: const WhatsAppSupportButton(),
    appBar: AppBar(
      title: Text(context.copy(hi: 'मेरा अकाउंट', en: 'My account')),
    ),
    bottomNavigationBar: const AppBottomNavigation(currentIndex: 4),
    body: ResponsivePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.lightGreen,
            child: Icon(
              Icons.person_outline,
              size: 44,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FutureBuilder<CustomerProfileIdentity>(
            future: _identity,
            builder: (context, snapshot) => Column(
              children: [
                Text(
                  snapshot.data?.name?.trim().isNotEmpty == true
                      ? snapshot.data!.name!
                      : context.copy(hi: 'ग्राहक', en: 'Customer'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  snapshot.hasData
                      ? '+91 ${AuthRepository.readableIndianMobile(snapshot.data!.phone)}'
                          .replaceFirst('+91 +91 ', '+91 ')
                      : context.copy(
                          hi: 'मोबाइल नंबर लोड हो रहा है…',
                          en: 'Loading mobile number…',
                        ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
                Text(
                  context.copy(
                    hi: 'प्राथमिक खाता नंबर',
                    en: 'Primary account number',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: ListTile(
              minTileHeight: 64,
              leading: const Icon(Icons.translate_rounded),
              title: Text(AppLocalizations.of(context)!.language),
              subtitle: Text(AppLocalizations.of(context)!.languageSubtitle),
              trailing: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: ref.watch(localeControllerProvider).languageCode,
                  onChanged: (value) {
                    if (value != null) {
                      ref
                          .read(localeControllerProvider.notifier)
                          .select(Locale(value));
                    }
                  },
                  items: const [
                    DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                    DropdownMenuItem(value: 'en', child: Text('English')),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: ListTile(
              minTileHeight: 64,
              leading: const Icon(Icons.location_on_outlined),
              title: Text(context.copy(hi: 'डिलीवरी पता', en: 'Delivery address')),
              subtitle: Text(
                context.copy(
                  hi: 'पता जोड़ें, बदलें, हटाएँ और डिफ़ॉल्ट पता चुनें',
                  en: 'Add, edit, delete and choose a default address',
                ),
              ),
              onTap: () => context.push('/addresses'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FutureBuilder<bool>(
            future: _pinStatus,
            builder: (context, snapshot) {
              final enrolled = snapshot.data ?? false;
              return Card(
                child: ListTile(
                  minTileHeight: 64,
                  leading: const Icon(Icons.pin_outlined),
                  title: const Text('PIN'),
                  subtitle: Text(
                    enrolled
                        ? '••••'
                        : context.copy(
                            hi: 'PIN अभी नहीं बना है',
                            en: 'PIN is not set yet',
                          ),
                  ),
                  trailing: snapshot.connectionState == ConnectionState.waiting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: snapshot.hasError
                              ? null
                              : () => _openPinDialog(enrolled),
                          child: Text(
                            enrolled
                                ? context.copy(hi: 'PIN बदलें', en: 'Change PIN')
                                : context.copy(hi: 'PIN बनाएँ', en: 'Create PIN'),
                          ),
                        ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                _link(context, Icons.notifications_outlined, 'सूचनाएँ', 'Notifications', '/notifications'),
                const Divider(height: 1),
                _link(context, Icons.menu_book_outlined, 'मासिक खाता', 'Monthly account', '/monthly-account'),
                const Divider(height: 1),
                _link(context, Icons.inventory_2_outlined, 'बल्क ऑर्डर पूछताछ', 'Bulk order enquiry', '/bulk-order'),
                const Divider(height: 1),
                _link(context, Icons.storefront_outlined, 'उत्पाद का स्रोत', 'Product source', '/source-story'),
                const Divider(height: 1),
                _link(context, Icons.support_agent_outlined, 'मदद और सहायता', 'Help & support', '/help'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(authRepositoryProvider)!.signOut();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout),
            label: Text(context.copy(hi: 'लॉग आउट करें', en: 'Log out')),
          ),
        ],
      ),
    ),
  );

  Widget _link(
    BuildContext context,
    IconData icon,
    String hi,
    String en,
    String route,
  ) => ListTile(
    minTileHeight: 56,
    leading: Icon(icon),
    title: Text(context.copy(hi: hi, en: en)),
    onTap: () => context.push(route),
  );
}

class _PinManagementDialog extends ConsumerStatefulWidget {
  const _PinManagementDialog({required this.enrolled});
  final bool enrolled;

  @override
  ConsumerState<_PinManagementDialog> createState() =>
      _PinManagementDialogState();
}

class _PinManagementDialogState extends ConsumerState<_PinManagementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPin = TextEditingController();
  final _newPin = TextEditingController();
  final _confirmPin = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _currentPin.dispose();
    _newPin.dispose();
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
      final repository = ref.read(authRepositoryProvider)!;
      if (widget.enrolled) {
        await repository.changePin(
          currentPin: _currentPin.text,
          newPin: _newPin.text,
        );
      } else {
        await repository.enrollPin(_newPin.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on CustomerAuthException catch (error) {
      if (mounted) setState(() => _error = _messageFor(error.code));
    } catch (_) {
      if (mounted) setState(() => _error = _messageFor('unknown'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _messageFor(String code) => switch (code) {
    'invalid_current_pin' => context.copy(
      hi: 'मौजूदा PIN सही नहीं है।',
      en: 'The current PIN is incorrect.',
    ),
    'temporarily_locked' => context.copy(
      hi: 'बहुत अधिक प्रयास हुए हैं। लगभग 15 मिनट बाद कोशिश करें।',
      en: 'Too many attempts. Try again in about 15 minutes.',
    ),
    'session_expired' => context.copy(
      hi: 'सत्र समाप्त हो गया है। दोबारा लॉग इन करें।',
      en: 'Your session expired. Please sign in again.',
    ),
    _ => context.copy(
      hi: 'PIN अपडेट नहीं हो सका। दोबारा कोशिश करें।',
      en: 'Could not update the PIN. Please try again.',
    ),
  };

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.enrolled
          ? context.copy(hi: 'PIN बदलें', en: 'Change PIN')
          : context.copy(hi: 'PIN बनाएँ', en: 'Create PIN'),
    ),
    content: SizedBox(
      width: 400,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.enrolled) ...[
              _pinField(_currentPin, context.copy(hi: 'मौजूदा PIN', en: 'Current PIN')),
              const SizedBox(height: AppSpacing.sm),
            ],
            _pinField(_newPin, context.copy(hi: 'नया PIN', en: 'New PIN')),
            const SizedBox(height: AppSpacing.sm),
            _pinField(
              _confirmPin,
              context.copy(hi: 'नया PIN दोबारा डालें', en: 'Confirm new PIN'),
              validator: (value) => value == _newPin.text
                  ? null
                  : context.copy(hi: 'दोनों PIN एक जैसे होने चाहिए।', en: 'Both PINs must match.'),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: const TextStyle(color: AppColors.error)),
              ),
            ],
          ],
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
            : Text(
                widget.enrolled
                    ? context.copy(hi: 'PIN बदलें', en: 'Change PIN')
                    : context.copy(hi: 'PIN बनाएँ', en: 'Create PIN'),
              ),
      ),
    ],
  );

  Widget _pinField(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    obscureText: _obscure,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ],
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: IconButton(
        tooltip: _obscure
            ? context.copy(hi: 'PIN दिखाएँ', en: 'Show PIN')
            : context.copy(hi: 'PIN छिपाएँ', en: 'Hide PIN'),
        onPressed: () => setState(() => _obscure = !_obscure),
        icon: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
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
      if (widget.enrolled && controller == _newPin && value == _currentPin.text) {
        return context.copy(
          hi: 'नया PIN पुराने PIN से अलग रखें।',
          en: 'Choose a PIN different from the current PIN.',
        );
      }
      return validator?.call(value);
    },
  );
}
