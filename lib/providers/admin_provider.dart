import 'package:flutter/material.dart';
import '../models/claim_model.dart';
import '../models/profile_model.dart';
import '../models/report_model.dart';
import '../repositories/admin_repository.dart';
import '../repositories/error_mapper.dart';
import '../repositories/report_repository.dart';

/// State management Admin Moderation Hub (laporan, klaim, dan pengguna).
class AdminProvider extends ChangeNotifier {
  AdminProvider({
    AdminRepository? adminRepository,
    ReportRepository? reportRepository,
  })  : _adminRepository = adminRepository ?? AdminRepository(),
        _reportRepository = reportRepository ?? ReportRepository();

  final AdminRepository _adminRepository;
  final ReportRepository _reportRepository;

  List<ReportModel> _reports = [];
  List<ClaimModel> _claims = [];
  List<ProfileModel> _users = [];
  String _searchQuery = '';
  String _statusFilter = 'all';
  bool _isLoading = false;
  String? _errorMessage;

  List<ReportModel> get reports => _reports;
  List<ClaimModel> get claims => _claims;
  List<ProfileModel> get users => _users;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalReports => _reports.length;
  int get resolvedReports =>
      _reports.where((r) => r.status == 'resolved').length;
  int get totalUsers => _users.length;

  Future<void> loadModerationData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _adminRepository.fetchAllReports(
          searchQuery: _searchQuery,
          statusFilter: _statusFilter,
        ),
        _adminRepository.fetchAllClaims(),
        _adminRepository.fetchAllUsers(),
      ]);
      _reports = results[0] as List<ReportModel>;
      _claims = results[1] as List<ClaimModel>;
      _users = results[2] as List<ProfileModel>;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setFilter({String? search, String? status}) async {
    if (search != null) _searchQuery = search;
    if (status != null) _statusFilter = status;
    await loadModerationData();
  }

  Future<bool> closeReport(String reportId) async {
    try {
      await _reportRepository.closeReport(reportId);
      await loadModerationData();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteReport(String reportId, {String? imagePath}) async {
    try {
      await _reportRepository.deleteReport(reportId, imagePath: imagePath);
      await loadModerationData();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }
}
