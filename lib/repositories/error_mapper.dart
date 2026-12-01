import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';

/// Exception aplikasi yang ramah pengguna dalam bahasa Indonesia.
class AppException implements Exception {
  const AppException(this.message, {this.isSessionExpired = false});

  final String message;
  final bool isSessionExpired;

  @override
  String toString() => message;
}

/// Memetakan error Supabase, jaringan, atau autentikasi menjadi pesan bahasa Indonesia yang jelas.
class ErrorMapper {
  ErrorMapper._();

  static AppException map(Object error, {String fallback = 'Terjadi kesalahan. Silakan coba lagi.'}) {
    if (error is AppException) return error;

    if (!SupabaseService.hasValidConfig) {
      return const AppException(
        'Konfigurasi Supabase belum diisi di file .env. Lihat README.md untuk petunjuk setup.',
      );
    }

    if (error is SocketException) {
      return const AppException(
        'Koneksi internet terputus. Periksa jaringan Anda lalu coba lagi.',
      );
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials') ||
          msg.contains('invalid_credentials')) {
        return const AppException('Email atau kata sandi salah.');
      }
      if (msg.contains('email not confirmed')) {
        return const AppException(
          'Email belum diverifikasi. Silakan cek kotak masuk email Anda.',
        );
      }
      if (msg.contains('already registered') ||
          msg.contains('user already exists')) {
        return const AppException('Email sudah terdaftar. Silakan masuk.');
      }
      if (msg.contains('jwt expired') ||
          msg.contains('refresh_token') ||
          msg.contains('session')) {
        return const AppException(
          'Sesi Anda telah kedaluwarsa. Silakan masuk kembali.',
          isSessionExpired: true,
        );
      }
      return AppException(error.message);
    }

    if (error is PostgrestException) {
      if (error.code == '23505') {
        if (error.message.contains('uq_one_pending_claim')) {
          return const AppException(
            'Anda sudah memiliki klaim yang sedang menunggu untuk laporan ini.',
          );
        }
        return const AppException('Data duplikat terdeteksi.');
      }
      if (error.code == '42501') {
        return const AppException(
          'Anda tidak memiliki izin untuk melakukan tindakan ini.',
        );
      }
      if (error.code == 'PGRST301' ||
          error.message.toLowerCase().contains('jwt')) {
        return const AppException(
          'Sesi Anda telah kedaluwarsa. Silakan masuk kembali.',
          isSessionExpired: true,
        );
      }
      return AppException(
        error.message.isNotEmpty ? error.message : fallback,
      );
    }

    if (error is StorageException) {
      return AppException('Gagal mengunggah foto: ${error.message}');
    }

    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception')) {
      return const AppException(
        'Gagal terhubung ke server. Periksa koneksi internet Anda.',
      );
    }

    return AppException(fallback);
  }
}
