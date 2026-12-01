import 'dart:io';
import 'package:flutter/material.dart';
import '../models/claim_model.dart';
import '../models/report_model.dart';
import '../repositories/claim_repository.dart';
import '../repositories/error_mapper.dart';
import '../repositories/report_repository.dart';

/// State management detail laporan, pengajuan klaim, dan review klaim.
class ClaimProvider extends ChangeNotifier {
  ClaimProvider({
    ReportRepository? reportRepository,
    ClaimRepository? claimRepository,
  })  : _reportRepository = reportRepository ?? ReportRepository(),
        _claimRepository = claimRepository ?? ClaimRepository();

  final ReportRepository _reportRepository;
  final ClaimRepository _claimRepository;

  ReportModel? _currentReport;
  List<ClaimModel> _reportClaims = [];
  ClaimModel? _selectedClaim;
  bool _isLoading = false;
  bool _isLoadingClaim = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  ReportModel? get currentReport => _currentReport;
  List<ClaimModel> get reportClaims => _reportClaims;
  ClaimModel? get selectedClaim => _selectedClaim;
  bool get isLoading => _isLoading;
  bool get isLoadingClaim => _isLoadingClaim;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Future<void> loadItemDetail(String reportId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final report = await _reportRepository.fetchReportDetail(reportId);
      final claims = await _claimRepository.fetchClaimsForReport(reportId);
      _currentReport = report;
      _reportClaims = claims;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _currentReport = null;
      _reportClaims = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadClaimDetail(String claimId) async {
    _isLoadingClaim = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _selectedClaim = await _claimRepository.fetchClaimDetail(claimId);
    } on AppException catch (e) {
      _errorMessage = e.message;
      _selectedClaim = null;
    } finally {
      _isLoadingClaim = false;
      notifyListeners();
    }
  }

  Future<bool> submitClaim({
    required String reportId,
    required String message,
    File? proofImageFile,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _claimRepository.submitClaim(
        reportId: reportId,
        message: message,
        proofImageFile: proofImageFile,
      );
      await loadItemDetail(reportId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> approveClaim(String claimId, {String? note}) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _claimRepository.approveClaim(claimId, note: note);
      await loadClaimDetail(claimId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectClaim(String claimId, {String? note}) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _claimRepository.rejectClaim(claimId, note: note);
      await loadClaimDetail(claimId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelApprovedClaim(String claimId, String reportId,
      {String? note}) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _claimRepository.cancelApprovedClaim(claimId, note: note);
      await loadItemDetail(reportId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }
}
