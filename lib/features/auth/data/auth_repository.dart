import 'package:apni_dairy/services/storage/local_identity_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  AuthRepository(this._client, this._identityStore);
  final SupabaseClient _client;
  final LocalIdentityStore _identityStore;
  User? get currentUser => _client.auth.currentUser;
  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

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

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    await _identityStore.saveEmail(email);
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );
    await _identityStore.saveEmail(email);
    return response.session != null;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    await _identityStore.clear();
  }
}
