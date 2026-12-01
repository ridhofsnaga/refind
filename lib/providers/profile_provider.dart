import 'dart:io';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../models/profile_model.dart';
import '../repositories/error_mapper.dart';
import '../repositories/profile_repository.dart';

/// State management profil pengguna, statistik personal, dan notifikasi.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({ProfileRepository? repository})
      : _repository = repository ?? ProfileRepository();

  final ProfileRepository _repository;

  ProfileModel? _profile;
  int _totalReports = 0;
  int _activeReports = 0;
  int _resolvedReports = 0;
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  ProfileModel? get profile => _profile;
  int get totalReports => _totalReports;
  int get activeReports => _activeReports;
  int get resolvedReports => _resolvedReports;
  List<NotificationModel> get notifications => _notifications;
  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<void> loadProfileAndStats() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getMyProfile(),
        _repository.getMyStats(),
      ]);
      _profile = results[0] as ProfileModel;
      final stats = results[1]
          as ({int totalReports, int activeReports, int resolvedReports});
      _totalReports = stats.totalReports;
      _activeReports = stats.activeReports;
      _resolvedReports = stats.resolvedReports;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ProfileModel?> updateProfile({
    required String fullName,
    String? phone,
    File? avatarFile,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateProfile(
        fullName: fullName,
        phone: phone,
        avatarFile: avatarFile,
      );
      _profile = updated;
      _isSaving = false;
      notifyListeners();
      return updated;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isSaving = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> loadNotifications({bool markRead = false}) async {
    try {
      _notifications = await _repository.getNotifications();
      notifyListeners();
      if (markRead && unreadNotificationsCount > 0) {
        await _repository.markAllNotificationsRead();
        _notifications = _notifications
            .map(
              (n) => NotificationModel(
                id: n.id,
                userId: n.userId,
                title: n.title,
                message: n.message,
                isRead: true,
                createdAt: n.createdAt,
              ),
            )
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }
}
