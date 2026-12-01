import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../models/notification_model.dart';
import '../models/profile_model.dart';
import '../services/supabase_service.dart';
import 'error_mapper.dart';

/// Repository manajemen profil pengguna, avatar, statistik, dan notifikasi.
class ProfileRepository {
  SupabaseClient get _client => SupabaseService.client;

  Future<ProfileModel> getMyProfile() async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AppException(
        'Sesi berakhir. Silakan masuk kembali.',
        isSessionExpired: true,
      );
    }
    try {
      final data =
          await _client.from('profiles').select().eq('id', user.id).single();
      return ProfileModel.fromJson(data);
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat profil.');
    }
  }

  Future<ProfileModel> updateProfile({
    required String fullName,
    String? phone,
    File? avatarFile,
  }) async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AppException(
        'Sesi berakhir. Silakan masuk kembali.',
        isSessionExpired: true,
      );
    }

    try {
      String? avatarUrl;
      if (avatarFile != null) {
        final path = '${user.id}/avatar.jpg';
        await _client.storage.from(AppConstants.profileImagesBucket).upload(
              path,
              avatarFile,
              fileOptions: const FileOptions(
                upsert: true,
                contentType: 'image/jpeg',
              ),
            );
        // Tambahkan timestamp cache-busting agar foto terbaru langsung tampil
        final publicUrl = _client.storage
            .from(AppConstants.profileImagesBucket)
            .getPublicUrl(path);
        avatarUrl = '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';
      }

      final updates = <String, dynamic>{
        'full_name': fullName.trim(),
        'phone': (phone?.trim().isEmpty ?? true) ? null : phone!.trim(),
      };
      if (avatarUrl != null) {
        updates['avatar_url'] = avatarUrl;
      }

      final updated = await _client
          .from('profiles')
          .update(updates)
          .eq('id', user.id)
          .select()
          .single();
      return ProfileModel.fromJson(updated);
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memperbarui profil.');
    }
  }

  Future<({int totalReports, int activeReports, int resolvedReports})>
      getMyStats() async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      return (totalReports: 0, activeReports: 0, resolvedReports: 0);
    }
    try {
      final rows = await _client
          .from('reports')
          .select('status')
          .eq('user_id', user.id);
      int total = 0;
      int active = 0;
      int resolved = 0;
      for (final row in rows) {
        total++;
        final status = row['status'] as String?;
        if (status == 'active' || status == 'claimed') active++;
        if (status == 'resolved') resolved++;
      }
      return (
        totalReports: total,
        activeReports: active,
        resolvedReports: resolved,
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat statistik profil.');
    }
  }

  Future<List<NotificationModel>> getNotifications() async {
    final user = SupabaseService.currentUser;
    if (user == null) return [];
    try {
      final rows = await _client
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(30);
      return rows.map((e) => NotificationModel.fromJson(e)).toList();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat notifikasi.');
    }
  }

  Future<void> markAllNotificationsRead() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);
    } catch (_) {
      // Abaikan jika gagal menandai notifikasi terbaca
    }
  }
}
