import 'package:flutter/material.dart';
import '../models/claim_model.dart';
import '../models/report_model.dart';
import '../repositories/claim_repository.dart';
import '../repositories/error_mapper.dart';
import '../repositories/report_repository.dart';

/// State management halaman Laporan Saya & Klaim Saya.
class MyReportsProvider extends ChangeNotifier {
  MyReportsProvider({
    ReportRepository? reportRepository,
    ClaimRepository? claimRepository,
  })  : _reportRepository = reportRepository ?? ReportRepository(),
        _claimRepository = claimRepository ?? ClaimRepository();

  final ReportRepository _reportRepository;
  final ClaimRepository _claimRepository;

  List<ReportModel> _myReports = [];
  List<ClaimModel> _myClaims = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<ReportModel> get myReports => _myReports;
  List<ClaimModel> get myClaims => _myClaims;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalReports => _myReports.length;
  int get activeCount =>
      _myReports.where((r) => r.status == 'active' || r.status == 'claimed').length;
  int get resolvedCount =>
      _myReports.where((r) => r.status == 'resolved').length;

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _reportRepository.fetchMyReports(),
        _claimRepository.fetchMyClaims(),
      ]);
      _myReports = results[0] as List<ReportModel>;
      _myClaims = results[1] as List<ClaimModel>;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
