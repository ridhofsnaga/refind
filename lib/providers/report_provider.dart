import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../models/category_model.dart';
import '../models/report_model.dart';
import '../repositories/error_mapper.dart';
import '../repositories/report_repository.dart';

/// State management daftar laporan Dashboard, pencarian, filter, paginasi, dan CRUD laporan.
class ReportProvider extends ChangeNotifier {
  ReportProvider({ReportRepository? repository})
      : _repository = repository ?? ReportRepository();

  final ReportRepository _repository;

  List<CategoryModel> _categories = [];
  List<ReportModel> _reports = [];
  int _todayCount = 0;

  // Filter & Search state
  String? _selectedType; // null = Semua, 'lost', 'found'
  int? _selectedCategoryId;
  String _selectedStatus = 'active'; // default Active sesuai PRD 5.4
  String _locationFilter = '';
  bool _newestFirst = true;
  String _searchQuery = '';

  // Pagination & loading state
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 0;
  String? _errorMessage;
  Timer? _searchDebounce;

  List<CategoryModel> get categories => _categories;
  List<ReportModel> get reports => _reports;
  int get todayCount => _todayCount;
  String? get selectedType => _selectedType;
  int? get selectedCategoryId => _selectedCategoryId;
  String get selectedStatus => _selectedStatus;
  String get locationFilter => _locationFilter;
  bool get newestFirst => _newestFirst;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  bool get hasActiveFilters =>
      _selectedType != null ||
      _selectedCategoryId != null ||
      _selectedStatus != 'active' ||
      _locationFilter.isNotEmpty ||
      !_newestFirst ||
      _searchQuery.isNotEmpty;

  Future<void> initDashboard() async {
    await Future.wait([
      loadCategories(),
      loadReports(reset: true),
      _loadTodayCount(),
    ]);
  }

  Future<void> loadCategories() async {
    try {
      _categories = await _repository.getCategories();
      notifyListeners();
    } catch (_) {
      // Kategori bisa di-retry saat refresh berikutnya
    }
  }

  Future<void> _loadTodayCount() async {
    _todayCount = await _repository.countTodayReports();
    notifyListeners();
  }

  Future<void> loadReports({bool reset = false}) async {
    if (reset) {
      _currentPage = 0;
      _hasMore = true;
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    } else {
      if (_isLoadingMore || !_hasMore || _isLoading) return;
      _isLoadingMore = true;
      notifyListeners();
    }

    try {
      final fetched = await _repository.fetchReports(
        type: _selectedType,
        categoryId: _selectedCategoryId,
        status: _selectedStatus,
        searchQuery: _searchQuery,
        locationFilter: _locationFilter,
        newestFirst: _newestFirst,
        page: _currentPage,
        pageSize: AppConstants.reportsPageSize,
      );

      if (reset) {
        _reports = fetched;
      } else {
        _reports = [..._reports, ...fetched];
      }

      _hasMore = fetched.length >= AppConstants.reportsPageSize;
      if (fetched.isNotEmpty) {
        _currentPage++;
      }
      _errorMessage = null;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void setTypeFilter(String? type) {
    if (_selectedType == type) return;
    _selectedType = type;
    loadReports(reset: true);
  }

  void setCategoryFilter(int? categoryId) {
    if (_selectedCategoryId == categoryId) return;
    _selectedCategoryId = categoryId;
    loadReports(reset: true);
  }

  void setAdvancedFilters({
    required String status,
    required String location,
    required bool newestFirst,
  }) {
    _selectedStatus = status;
    _locationFilter = location.trim();
    _newestFirst = newestFirst;
    loadReports(reset: true);
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceMs),
      () => loadReports(reset: true),
    );
    notifyListeners();
  }

  void resetFilters() {
    _searchDebounce?.cancel();
    _selectedType = null;
    _selectedCategoryId = null;
    _selectedStatus = 'active';
    _locationFilter = '';
    _newestFirst = true;
    _searchQuery = '';
    loadReports(reset: true);
  }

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
    final created = await _repository.createReport(
      type: type,
      title: title,
      categoryId: categoryId,
      description: description,
      location: location,
      incidentDate: incidentDate,
      contactInfo: contactInfo,
      imageFile: imageFile,
    );
    await Future.wait([loadReports(reset: true), _loadTodayCount()]);
    return created;
  }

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
    final updated = await _repository.updateReport(
      reportId: reportId,
      type: type,
      title: title,
      categoryId: categoryId,
      description: description,
      location: location,
      incidentDate: incidentDate,
      contactInfo: contactInfo,
      existingImagePath: existingImagePath,
      newImageFile: newImageFile,
    );
    await loadReports(reset: true);
    return updated;
  }

  Future<void> markAsResolved(String reportId) async {
    await _repository.markAsResolved(reportId);
    await loadReports(reset: true);
  }

  Future<void> closeReport(String reportId) async {
    await _repository.closeReport(reportId);
    await loadReports(reset: true);
  }

  Future<void> deleteReport(String reportId, {String? imagePath}) async {
    await _repository.deleteReport(reportId, imagePath: imagePath);
    _reports.removeWhere((r) => r.id == reportId);
    notifyListeners();
    await _loadTodayCount();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
