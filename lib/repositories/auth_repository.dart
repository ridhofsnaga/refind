import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile_model.dart';
import '../services/supabase_service.dart';
import 'error_mapper.dart';

/// Repository autentikasi pengguna via Supabase Auth.
class AuthRepository {
  SupabaseClient get _client => SupabaseService.client;

  User? get currentUser => SupabaseService.currentUser;
  Session? get currentSession => SupabaseService.currentSession;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal masuk. Periksa data Anda.');
    }
  }

  Future<AuthResponse> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      final cleanPhone = phone?.trim();
      return await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          if (cleanPhone != null && cleanPhone.isNotEmpty) 'phone': cleanPhone,
        },
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal mendaftar. Coba lagi.');
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal mengirim tautan reset sandi.');
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal keluar dari akun.');
    }
  }

  Future<ProfileModel?> fetchCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (data == null) return null;
      return ProfileModel.fromJson(data);
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat profil pengguna.');
    }
  }
}
