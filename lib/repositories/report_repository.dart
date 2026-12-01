import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/date_formatter.dart';
import '../models/category_model.dart';
import '../models/profile_model.dart';
import '../models/report_model.dart';
import '../services/supabase_service.dart';
import 'error_mapper.dart';

/// Repository CRUD laporan barang hilang/ditemukan, pencarian, filter, dan paginasi.
class ReportRepository {
  SupabaseClient get _client => SupabaseService.client;
  final _uuid = const Uuid();

  String? getPublicItemImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    return _client.storage.from(AppConstants.itemImagesBucket).getPublicUrl(path);
  }

  Future<List<CategoryModel>> getCategories() async {
    try {
      final rows = await _client.from('categories').select().order('id');
      return rows.map((e) => CategoryModel.fromJson(e)).toList();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat daftar kategori.');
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
            final profile = PublicProfileModel.fromJson(row);
            map[profile.id] = profile;
          }
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  /// Mengambil daftar laporan dengan filter, pencarian ilike, dan pagination.
  Future<List<ReportModel>> fetchReports({
    String? type,
    int? categoryId,
    String? status = 'active',
    String? searchQuery,
    String? locationFilter,
    bool newestFirst = true,
    int page = 0,
    int pageSize = AppConstants.reportsPageSize,
  }) async {
    try {
      var query = _client.from('reports').select('*, categories(*)');

      if (type != null && type.isNotEmpty) {
        query = query.eq('type', type);
      }
      if (categoryId != null) {
        query = query.eq('category_id', categoryId);
      }
      if (status != null && status.isNotEmpty && status != 'all') {
        query = query.eq('status', status);
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        query = query.ilike('title', '%${searchQuery.trim()}%');
      }
      if (locationFilter != null && locationFilter.trim().isNotEmpty) {
        query = query.ilike('location', '%${locationFilter.trim()}%');
      }

      final from = page * pageSize;
      final to = from + pageSize - 1;

      final rows = await query
          .order('created_at', ascending: !newestFirst)
          .range(from, to);

      final userIds =
          rows.map((e) => e['user_id'] as String).toList(growable: false);
      final profiles = await _fetchPublicProfiles(userIds);

      return rows.map((row) {
        final uid = row['user_id'] as String;
        final profile = profiles[uid];
        final imagePath = row['image_path'] as String?;
        return ReportModel.fromJson(
          row,
          imageUrl: getPublicItemImageUrl(imagePath),
          reporterName: profile?.fullName,
          reporterAvatarUrl: profile?.avatarUrl,
        );
      }).toList();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat daftar laporan.');
    }
  }

  /// Menghitung jumlah laporan baru yang dibuat hari ini.
  Future<int> countTodayReports() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day).toUtc();
      final rows = await _client
          .from('reports')
          .select('id')
          .gte('created_at', startOfDay.toIso8601String());
      return rows.length;
    } catch (_) {
      return 0;
    }
  }

  /// Mengambil detail satu laporan beserta kontak (jika diizinkan RLS).
  Future<ReportModel> fetchReportDetail(String reportId) async {
    try {
      final row = await _client
          .from('reports')
          .select('*, categories(*)')
          .eq('id', reportId)
          .maybeSingle();

      if (row == null) {
        throw const AppException('Laporan tidak tersedia atau telah dihapus.');
      }

      final uid = row['user_id'] as String;
      final profiles = await _fetchPublicProfiles([uid]);
      final profile = profiles[uid];

      // Query report_contacts: RLS mengembalikan null jika user tidak berhak
      String? contactInfo;
      try {
        final contactRow = await _client
            .from('report_contacts')
            .select('contact_info')
            .eq('report_id', reportId)
            .maybeSingle();
        contactInfo = contactRow?['contact_info'] as String?;
      } catch (_) {
        contactInfo = null;
      }

      // Hitung jumlah klaim terkait yang terlihat oleh user
      int claimCount = 0;
      int pendingCount = 0;
      try {
        final claims = await _client
            .from('claims')
            .select('status')
            .eq('report_id', reportId);
        claimCount = claims.length;
        pendingCount =
            claims.where((c) => c['status'] == 'pending').length;
      } catch (_) {}

      return ReportModel.fromJson(
        row,
        imageUrl: getPublicItemImageUrl(row['image_path'] as String?),
        reporterName: profile?.fullName,
        reporterAvatarUrl: profile?.avatarUrl,
        contactInfo: contactInfo,
        claimCount: claimCount,
        pendingClaimCount: pendingCount,
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat detail laporan.');
    }
  }

  /// Mengambil laporan milik pengguna yang sedang login.
  Future<List<ReportModel>> fetchMyReports() async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AppException(
        'Sesi berakhir. Silakan masuk kembali.',
        isSessionExpired: true,
      );
    }

    try {
      final rows = await _client
          .from('reports')
          .select('*, categories(*)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      final reportIds = rows.map((e) => e['id'] as String).toList();
      final claimStats = <String, ({int total, int pending})>{};
      final contactMap = <String, String>{};

      if (reportIds.isNotEmpty) {
        final claimRows = await _client
            .from('claims')
            .select('report_id, status')
            .inFilter('report_id', reportIds);
        for (final c in claimRows) {
          final rid = c['report_id'] as String;
          final prev = claimStats[rid] ?? (total: 0, pending: 0);
          claimStats[rid] = (
            total: prev.total + 1,
            pending: prev.pending + (c['status'] == 'pending' ? 1 : 0),
          );
        }

        try {
          final contactRows = await _client
              .from('report_contacts')
              .select('report_id, contact_info')
              .inFilter('report_id', reportIds);
          for (final row in contactRows) {
            contactMap[row['report_id'] as String] =
                row['contact_info'] as String;
          }
        } catch (_) {}
      }

      return rows.map((row) {
        final id = row['id'] as String;
        final stats = claimStats[id] ?? (total: 0, pending: 0);
        return ReportModel.fromJson(
          row,
          imageUrl: getPublicItemImageUrl(row['image_path'] as String?),
          contactInfo: contactMap[id],
          claimCount: stats.total,
          pendingClaimCount: stats.pending,
        );
      }).toList();
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memuat laporan Anda.');
    }
  }

  /// Membuat laporan baru; upload foto dilakukan lebih dulu agar tidak tersimpan setengah jadi.
  Future<ReportModel> createReport({
    required String type,
    required String title,
    required int categoryId,
    required String description,
    required String location,
    required DateTime incidentDate,
    required String contactInfo,
    File? imageFile,
  }) async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AppException(
        'Sesi berakhir. Silakan masuk kembali.',
        isSessionExpired: true,
      );
    }

    String? uploadedPath;
    String? insertedReportId;
    try {
      if (imageFile != null) {
        uploadedPath = '$type/${user.id}/${_uuid.v4()}.jpg';
        await _client.storage.from(AppConstants.itemImagesBucket).upload(
              uploadedPath,
              imageFile,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
      }

      final inserted = await _client
          .from('reports')
          .insert({
            'user_id': user.id,
            'category_id': categoryId,
            'title': title.trim(),
            'description': description.trim(),
            'image_path': uploadedPath,
            'type': type,
            'location': location.trim(),
            'incident_date': DateFormatter.formatDateOnlyForDb(incidentDate),
          })
          .select('*, categories(*)')
          .single();

      insertedReportId = inserted['id'] as String;
      await _client.from('report_contacts').insert({
        'report_id': insertedReportId,
        'contact_info': contactInfo.trim(),
      });

      return ReportModel.fromJson(
        inserted,
        imageUrl: getPublicItemImageUrl(uploadedPath),
        contactInfo: contactInfo.trim(),
      );
    } catch (e) {
      // Bersihkan baris laporan & foto jika salah satu langkah gagal
      if (insertedReportId != null) {
        try {
          await _client.from('reports').delete().eq('id', insertedReportId);
        } catch (_) {}
      }
      if (uploadedPath != null) {
        try {
          await _client.storage
              .from(AppConstants.itemImagesBucket)
              .remove([uploadedPath]);
        } catch (_) {}
      }
      throw ErrorMapper.map(e, fallback: 'Gagal mengirim laporan.');
    }
  }

  /// Mengubah laporan milik sendiri (selama belum resolved).
  Future<ReportModel> updateReport({
    required String reportId,
    required String type,
    required String title,
    required int categoryId,
    required String description,
    required String location,
    required DateTime incidentDate,
    required String contactInfo,
    String? existingImagePath,
    File? newImageFile,
  }) async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AppException(
        'Sesi berakhir. Silakan masuk kembali.',
        isSessionExpired: true,
      );
    }

    String? finalImagePath = existingImagePath;
    try {
      if (newImageFile != null) {
        final newPath = '$type/${user.id}/${_uuid.v4()}.jpg';
        await _client.storage.from(AppConstants.itemImagesBucket).upload(
              newPath,
              newImageFile,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
        finalImagePath = newPath;
      }

      final updated = await _client
          .from('reports')
          .update({
            'category_id': categoryId,
            'title': title.trim(),
            'description': description.trim(),
            'image_path': finalImagePath,
            'type': type,
            'location': location.trim(),
            'incident_date': DateFormatter.formatDateOnlyForDb(incidentDate),
          })
          .eq('id', reportId)
          .select('*, categories(*)')
          .single();

      await _client.from('report_contacts').upsert({
        'report_id': reportId,
        'contact_info': contactInfo.trim(),
      });

      if (newImageFile != null &&
          existingImagePath != null &&
          existingImagePath.isNotEmpty) {
        try {
          await _client.storage
              .from(AppConstants.itemImagesBucket)
              .remove([existingImagePath]);
        } catch (_) {}
      }

      return ReportModel.fromJson(
        updated,
        imageUrl: getPublicItemImageUrl(finalImagePath),
        contactInfo: contactInfo.trim(),
      );
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal memperbarui laporan.');
    }
  }

  Future<void> markAsResolved(String reportId) async {
    try {
      await _client.from('reports').update({
        'status': 'resolved',
        'resolved_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', reportId);
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal menandai laporan selesai.');
    }
  }

  Future<void> closeReport(String reportId) async {
    try {
      await _client
          .from('reports')
          .update({'status': 'closed'}).eq('id', reportId);
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal menutup laporan.');
    }
  }

  Future<void> deleteReport(String reportId, {String? imagePath}) async {
    try {
      await _client.from('reports').delete().eq('id', reportId);
      if (imagePath != null && imagePath.isNotEmpty) {
        try {
          await _client.storage
              .from(AppConstants.itemImagesBucket)
              .remove([imagePath]);
        } catch (_) {}
      }
    } catch (e) {
      throw ErrorMapper.map(e, fallback: 'Gagal menghapus laporan.');
    }
  }
}
