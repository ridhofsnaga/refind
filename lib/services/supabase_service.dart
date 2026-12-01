import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pembungkus inisialisasi dan akses SupabaseClient agar terpusat.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;
  static bool _hasValidConfig = false;

  static bool get isInitialized => _initialized;
  static bool get hasValidConfig => _hasValidConfig;

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser => _initialized ? client.auth.currentUser : null;
  static Session? get currentSession =>
      _initialized ? client.auth.currentSession : null;

  static Future<void> initialize() async {
    if (_initialized) return;

    final rawUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
    final rawKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';

    final isPlaceholder = rawUrl.isEmpty ||
        rawKey.isEmpty ||
        rawUrl.contains('your-project-id') ||
        rawKey.contains('your-supabase-anon-key');

    _hasValidConfig = !isPlaceholder && rawUrl.startsWith('http');

    final url = rawUrl.startsWith('http')
        ? rawUrl
        : 'https://placeholder.supabase.co';
    final anonKey = rawKey.isNotEmpty ? rawKey : 'placeholder-anon-key';

    await Supabase.initialize(
      url: url,
      publishableKey: anonKey,
    );
    _initialized = true;
  }
}
