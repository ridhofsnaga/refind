import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../models/claim_model.dart';
import '../models/profile_model.dart';
import '../services/supabase_service.dart';
import 'error_mapper.dart';

/// Repository pengajuan klaim, daftar klaim masuk/keluar, dan review klaim.
class ClaimRepository {
  SupabaseClient get _client => SupabaseService.client;
  final _uuid = const Uuid();

  Future<String?> _getSignedProofUrl(String? path) async {
    if (path == null || path.isEmpty) return null;
    try {
      return await _client.storage
          .from(AppConstants.claimProofsBucket)
          .createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, PublicProfileModel>> _fetchPublicProfiles(
      List<String> userIds) async {
    final uniqueIds = userIds.toSet().toList();
    if (uniqueIds.isEmpty) return {};
    try {
      final result = await _client.rpc(
        'get_public_profiles',
        params: {'user_ids': uniqueIds},
      );
      final map = <String, PublicProfileModel>{};
      if (result is List) {
        for (final row in result) {
          if (row is Map<String, dynamic>) {
            final p = PublicProfileModel.fromJson(row);
            map[p.id] = p;
          }
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  /// Mengambil daftar klaim untuk suatu laporan (terlihat oleh pelapor, admin, atau pengklaim sendiri via RLS).
  Future<List<ClaimModel>> fetchClaimsForReport(String reportId) async {
    try {
      final rows = await _client
          .from('claims')
          .select()
          .eq('report_id', reportId)
          .order('created_at', ascending: false);

      final claimantIds =
          rows.map((e) => e['claimant_id'] as String).toList(growable: false);
      final profiles = await _fetchPublicProfiles(claimantIds);

      final List<ClaimModel> claims = [];
      for (final row in rows) {
        final cid = row['claimant_id'] as String;
        final profile = profiles[cid];
        final signedProof =
            await _getSignedProofUrl(row['proof_image_path'] as String?);
        claims.add(
          ClaimModel.fromJson(
            row,
            proofImageUrl: signedProof,
            claimantName: profile?.fullName,
            claimantAvatarUrl: profile?.avatarUrl,
          ),
        );
      }
      return claims;
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat daftar klaim.');
    }
  }

  /// Mengambil detail satu klaim beserta info laporan terkait.
  Future<ClaimModel> fetchClaimDetail(String claimId) async {
    try {
      final row = await _client
          .from('claims')
          .select('*, reports(id, title, type, status, location, image_path)')
          .eq('id', claimId)
          .maybeSingle();

      if (row == null) {
        throw const AppException('Klaim tidak ditemukan atau laporan telah dihapus.');
      }

      final cid = row['claimant_id'] as String;
      final profiles = await _fetchPublicProfiles([cid]);
      final profile = profiles[cid];
      final signedProof =
          await _getSignedProofUrl(row['proof_image_path'] as String?);

      final reportMap = row['reports'] as Map<String, dynamic>?;
      final reportImgPath = reportMap?['image_path'] as String?;
      final reportImgUrl = (reportImgPath != null && reportImgPath.isNotEmpty)
          ? _client.storage
              .from(AppConstants.itemImagesBucket)
              .getPublicUrl(reportImgPath)
          : null;

      return ClaimModel.fromJson(
        row,
        proofImageUrl: signedProof,
        claimantName: profile?.fullName,
        claimantAvatarUrl: profile?.avatarUrl,
        reportImageUrl: reportImgUrl,
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat detail klaim.');
    }
  }

  /// Mengambil daftar klaim yang diajukan oleh pengguna saat ini (tab Klaim Saya).
  Future<List<ClaimModel>> fetchMyClaims() async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AppException(
        'Sesi berakhir. Silakan masuk kembali.',
        isSessionExpired: true,
      );
    }

    try {
      final rows = await _client
          .from('claims')
          .select('*, reports(id, title, type, status, location, image_path)')
          .eq('claimant_id', user.id)
          .order('created_at', ascending: false);

      // Ambil kontak untuk klaim yang sudah approved (RLS hanya kembalikan jika approved)
      final approvedReportIds = rows
          .where((r) => r['status'] == 'approved')
          .map((r) => r['report_id'] as String)
          .toList();
      final Map<String, String> unlockedContacts = {};
      if (approvedReportIds.isNotEmpty) {
        try {
          final contacts = await _client
              .from('report_contacts')
              .select('report_id, contact_info')
              .inFilter('report_id', approvedReportIds);
          for (final c in contacts) {
            unlockedContacts[c['report_id'] as String] =
                c['contact_info'] as String;
          }
        } catch (_) {}
      }

      final List<ClaimModel> result = [];
      for (final row in rows) {
        final reportMap = row['reports'] as Map<String, dynamic>?;
        final reportImgPath = reportMap?['image_path'] as String?;
        final reportImgUrl = (reportImgPath != null && reportImgPath.isNotEmpty)
            ? _client.storage
                .from(AppConstants.itemImagesBucket)
                .getPublicUrl(reportImgPath)
            : null;
        final rid = row['report_id'] as String;
        result.add(
          ClaimModel.fromJson(
            row,
            reportImageUrl: reportImgUrl,
            unlockedContactInfo: unlockedContacts[rid],
          ),
        );
      }
      return result;
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat daftar klaim Anda.');
    }
  }

  /// Mengajukan klaim pada laporan orang lain.
  Future<ClaimModel> submitClaim({
    required String reportId,
    required String message,
    File? proofImageFile,
  }) async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AppException(
        'Sesi berakhir. Silakan masuk kembali.',
        isSessionExpired: true,
      );
    }

    String? proofPath;
    try {
      if (proofImageFile != null) {
        proofPath = '${user.id}/${_uuid.v4()}.jpg';
        await _client.storage.from(AppConstants.claimProofsBucket).upload(
              proofPath,
              proofImageFile,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
      }

      final inserted = await _client
          .from('claims')
          .insert({
            'report_id': reportId,
            'claimant_id': user.id,
            'message': message.trim(),
            'proof_image_path': proofPath,
          })
          .select()
          .single();

      return ClaimModel.fromJson(inserted);
    } catch (e) {
      if (proofPath != null) {
        try {
          await _client.storage
              .from(AppConstants.claimProofsBucket)
              .remove([proofPath]);
        } catch (_) {}
      }
      throw ErrorMapper.map(e, fallback: 'Gagal mengirim pengajuan klaim.');
    }
  }

  Future<void> approveClaim(String claimId, {String? note}) async {
    try {
      await _client.rpc(
        'approve_claim',
        params: {'p_claim_id': claimId, 'p_note': note},
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal menyetujui klaim.');
    }
  }

  Future<void> rejectClaim(String claimId, {String? note}) async {
    try {
      await _client.rpc(
        'reject_claim',
        params: {'p_claim_id': claimId, 'p_note': note},
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal menolak klaim.');
    }
  }

  Future<void> cancelApprovedClaim(String claimId, {String? note}) async {
    try {
      await _client.rpc(
        'cancel_approved_claim',
        params: {'p_claim_id': claimId, 'p_note': note},
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal membatalkan persetujuan klaim.');
    }
  }
}
