import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../models/profile_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/error_mapper.dart';
import '../services/supabase_service.dart';

/// State management autentikasi, sesi pengguna, dan onboarding.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository() {
    _initAuthListener();
  }

  final AuthRepository _repository;
  StreamSubscription<AuthState>? _authSub;

  ProfileModel? _profile;
  bool _isLoading = false;
  bool _initialized = false;
  bool _hasSeenOnboarding = false;
  bool _sessionExpired = false;
  String? _errorMessage;

  ProfileModel? get profile => _profile;
  User? get currentUser => _repository.currentUser;
  bool get isAuthenticated => _repository.currentSession != null;
  bool get isAdmin => _profile?.isAdmin ?? false;
  bool get isLoading => _isLoading;
  bool get initialized => _initialized;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get sessionExpired => _sessionExpired;
  String? get errorMessage => _errorMessage;

  void _initAuthListener() {
    if (!SupabaseService.isInitialized) return;
    _authSub = _repository.onAuthStateChange.listen((event) async {
      if (event.event == AuthChangeEvent.signedOut) {
        _profile = null;
        notifyListeners();
      } else if (event.event == AuthChangeEvent.signedIn ||
          event.event == AuthChangeEvent.tokenRefreshed) {
        _sessionExpired = false;
        await refreshProfile();
      }
    });
  }

  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    _hasSeenOnboarding =
        prefs.getBool(AppConstants.prefOnboardingSeen) ?? false;

    if (isAuthenticated && SupabaseService.hasValidConfig) {
      try {
        _profile = await _repository.fetchCurrentProfile();
      } on AppException catch (e) {
        if (e.isSessionExpired) {
          await handleSessionExpired();
        }
      } catch (_) {}
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefOnboardingSeen, true);
    _hasSeenOnboarding = true;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (!isAuthenticated || !SupabaseService.hasValidConfig) return;
    try {
      _profile = await _repository.fetchCurrentProfile();
      notifyListeners();
    } on AppException catch (e) {
      if (e.isSessionExpired) {
        await handleSessionExpired();
      }
    } catch (_) {}
  }

  void setProfile(ProfileModel updated) {
    _profile = updated;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    _sessionExpired = false;
    try {
      await _repository.signIn(email: email, password: password);
      _profile = await _repository.fetchCurrentProfile();
      _setLoading(false);
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    }
  }

  /// Mengembalikan record: success dan apakah memerlukan verifikasi email.
  Future<({bool success, bool needsEmailConfirmation})> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final response = await _repository.signUp(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
      );
      if (response.session != null) {
        _profile = await _repository.fetchCurrentProfile();
        _setLoading(false);
        return (success: true, needsEmailConfirmation: false);
      }
      _setLoading(false);
      return (success: true, needsEmailConfirmation: true);
    } on AppException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return (success: false, needsEmailConfirmation: false);
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await _repository.resetPassword(email);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _repository.signOut();
    } catch (_) {}
    _profile = null;
    _sessionExpired = false;
    _errorMessage = null;
    _setLoading(false);
  }

  Future<void> handleSessionExpired() async {
    _sessionExpired = true;
    _profile = null;
    try {
      await _repository.signOut();
    } catch (_) {}
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
