import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerAuthException implements Exception {
  const CustomerAuthException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

class CustomerProfileIdentity {
  const CustomerProfileIdentity({required this.phone, this.name});

  final String phone;
  final String? name;
}

class AuthRepository {
  AuthRepository(this._client);
  final SupabaseClient _client;
  User? get currentUser => _client.auth.currentUser;
  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

  bool get hasCustomerSession {
    final user = currentUser;
    return user != null &&
        !user.isAnonymous &&
        user.appMetadata['internal_admin_gate'] != true;
  }

  Future<User> ensureLightweightSession() async {
    final existing = _client.auth.currentUser;
    if (existing != null) return existing;
    final response = await _client.auth.signInAnonymously();
    final user = response.user;
    if (user == null) {
      throw const AuthException('Could not start checkout. Please try again.');
    }
    return user;
  }

  static String normalizeIndianMobile(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(digits)) {
      throw const FormatException('Invalid Indian mobile number');
    }
    return '+91$digits';
  }

  static String readableIndianMobile(String normalized) {
    final digits = normalized.replaceFirst('+91', '');
    return digits.length == 10
        ? '${digits.substring(0, 5)} ${digits.substring(5)}'
        : normalized;
  }

  Future<void> registerWithPin({required String phone, required String pin}) =>
      _authenticate(action: 'register', phone: phone, pin: pin);

  Future<void> signInWithPin({required String phone, required String pin}) =>
      _authenticate(action: 'login', phone: phone, pin: pin);

  Future<void> migrateLegacyAccount({
    required String phone,
    required String pin,
    required String email,
    required String password,
  }) => _authenticate(
    action: 'migrate',
    phone: phone,
    pin: pin,
    extra: {'email': email.trim().toLowerCase(), 'password': password},
  );

  Future<bool> isPinEnrolled() async {
    final data = await _invoke({'action': 'status'});
    return data['enrolled'] == true;
  }

  Future<void> enrollPin(String pin) async {
    await _invoke({'action': 'enroll', 'pin': pin});
  }

  Future<void> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    await _invoke({
      'action': 'change',
      'current_pin': currentPin,
      'new_pin': newPin,
    });
  }

  Future<CustomerProfileIdentity> fetchProfileIdentity() async {
    final userId = currentUser?.id;
    if (userId == null) {
      throw const CustomerAuthException('session_expired', 'Session expired.');
    }
    final row = await _client
        .from('customers')
        .select('name,phone')
        .eq('id', userId)
        .single();
    final phone = row['phone'] as String?;
    if (phone == null || phone.isEmpty) {
      throw const CustomerAuthException(
        'profile_unavailable',
        'Customer profile is unavailable.',
      );
    }
    return CustomerProfileIdentity(name: row['name'] as String?, phone: phone);
  }

  Future<void> _authenticate({
    required String action,
    required String phone,
    required String pin,
    Map<String, dynamic> extra = const {},
  }) async {
    final normalized = normalizeIndianMobile(phone);
    final data = await _invoke({
      'action': action,
      'phone': normalized,
      'pin': pin,
      ...extra,
    });
    final session = data['session'];
    if (session is! Map) {
      throw const CustomerAuthException(
        'invalid_response',
        'Authentication service returned an invalid response.',
      );
    }
    final refreshToken = session['refresh_token'];
    final accessToken = session['access_token'];
    if (refreshToken is! String ||
        refreshToken.isEmpty ||
        accessToken is! String ||
        accessToken.isEmpty) {
      throw const CustomerAuthException(
        'invalid_response',
        'Authentication session was not created.',
      );
    }
    await _client.auth.setSession(refreshToken, accessToken: accessToken);
  }

  Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    try {
      final response = await _client.functions.invoke(
        'customer-pin-auth',
        body: body,
      );
      final data = response.data;
      if (data is! Map) {
        throw const CustomerAuthException(
          'invalid_response',
          'Authentication service returned an invalid response.',
        );
      }
      return Map<String, dynamic>.from(data);
    } on FunctionException catch (error) {
      final details = error.details;
      final code = details is Map && details['code'] is String
          ? details['code'] as String
          : error.status == 429
          ? 'temporarily_locked'
          : 'service_unavailable';
      throw CustomerAuthException(code, _safeAuthMessage(code));
    }
  }

  static String _safeAuthMessage(String code) => switch (code) {
    'invalid_input' => 'Please check your information and try again.',
    'invalid_credentials' => 'The mobile number or PIN is incorrect.',
    'duplicate_phone' => 'An account already exists for this mobile number.',
    'legacy_account' =>
      'This mobile number belongs to an older account. Link it to a PIN first.',
    'temporarily_locked' => 'Too many attempts. Try again later.',
    'session_expired' => 'Your session could not be verified. Sign in again.',
    'invalid_pin' => 'Please check the PIN and try again.',
    _ => 'Authentication is temporarily unavailable.',
  };

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
