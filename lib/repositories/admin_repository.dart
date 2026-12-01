import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../models/claim_model.dart';
import '../models/profile_model.dart';
import '../models/report_model.dart';
import '../services/supabase_service.dart';
import 'error_mapper.dart';

/// Repository khusus moderator/admin untuk memantau seluruh laporan, klaim, dan pengguna.
class AdminRepository {
  SupabaseClient get _client => SupabaseService.client;

  Future<List<ReportModel>> fetchAllReports({
    String? searchQuery,
    String? statusFilter,
  }) async {
    try {
      var query = _client.from('reports').select('*, categories(*)');
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          statusFilter != 'all') {
        query = query.eq('status', statusFilter);
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        query = query.ilike('title', '%${searchQuery.trim()}%');
      }

      final rows = await query.order('created_at', ascending: false).limit(100);

      // Admin dapat membaca tabel profiles secara langsung via RLS is_admin()
      final userIds = rows.map((e) => e['user_id'] as String).toSet().toList();
      final Map<String, ProfileModel> profileMap = {};
      if (userIds.isNotEmpty) {
        final profiles = await _client
            .from('profiles')
            .select()
            .inFilter('id', userIds);
        for (final p in profiles) {
          final model = ProfileModel.fromJson(p);
          profileMap[model.id] = model;
        }
      }

      return rows.map((row) {
        final uid = row['user_id'] as String;
        final imgPath = row['image_path'] as String?;
        return ReportModel.fromJson(
          row,
          imageUrl: (imgPath != null && imgPath.isNotEmpty)
              ? _client.storage
                  .from(AppConstants.itemImagesBucket)
                  .getPublicUrl(imgPath)
              : null,
          reporterName: profileMap[uid]?.fullName,
          reporterAvatarUrl: profileMap[uid]?.avatarUrl,
        );
      }).toList();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat data moderasi laporan.');
    }
  }

  Future<List<ClaimModel>> fetchAllClaims() async {
    try {
      final rows = await _client
          .from('claims')
          .select('*, reports(id, title, type, status, location, image_path)')
          .order('created_at', ascending: false)
          .limit(100);

      final claimantIds =
          rows.map((e) => e['claimant_id'] as String).toSet().toList();
      final Map<String, ProfileModel> profileMap = {};
      if (claimantIds.isNotEmpty) {
        final profiles = await _client
            .from('profiles')
            .select()
            .inFilter('id', claimantIds);
        for (final p in profiles) {
          final model = ProfileModel.fromJson(p);
          profileMap[model.id] = model;
        }
      }

      return rows.map((row) {
        final cid = row['claimant_id'] as String;
        return ClaimModel.fromJson(
          row,
          claimantName: profileMap[cid]?.fullName,
          claimantAvatarUrl: profileMap[cid]?.avatarUrl,
        );
      }).toList();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat daftar klaim.');
    }
  }

  Future<List<ProfileModel>> fetchAllUsers() async {
    try {
      final rows = await _client
          .from('profiles')
          .select()
          .order('created_at', ascending: false)
          .limit(100);
      return rows.map((e) => ProfileModel.fromJson(e)).toList();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat daftar pengguna.');
    }
  }
}
