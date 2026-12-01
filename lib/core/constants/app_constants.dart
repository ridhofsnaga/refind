import 'package:flutter/material.dart';

/// Konstanta global aplikasi ReFind (spacing, radius, bucket storage, dan kategori).
class AppConstants {
  AppConstants._();

  static const String appName = 'ReFind';
  static const String tagline = 'Setiap barang hilang pantas ditemukan.';

  // Spacing & Radius sesuai PRD Bagian 7.4
  static const double screenPadding = 20.0;
  static const double cardRadius = 24.0;
  static const double sheetRadius = 32.0;
  static const double inputRadius = 16.0;
  static const double pillRadius = 999.0;

  // Pagination & Debounce
  static const int reportsPageSize = 14;
  static const int searchDebounceMs = 400;

  // Batas Upload Foto (PRD 5.3 & 8.5)
  static const int maxImageSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const int maxImageDimensionPx = 1280;
  static const int imageQuality = 80;
  static const List<String> allowedImageExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  // Supabase Storage Buckets
  static const String itemImagesBucket = 'item-images';
  static const String profileImagesBucket = 'profile-images';
  static const String claimProofsBucket = 'claim-proofs';

  // SharedPreferences Keys
  static const String prefOnboardingSeen = 'has_seen_onboarding';

  /// Pemetaan nama kategori database ke label bahasa Indonesia.
  static String categoryLabel(String dbName) {
    switch (dbName) {
      case 'Electronics':
        return 'Elektronik';
      case 'Wallet & Money':
        return 'Dompet & Uang';
      case 'Documents & ID':
        return 'Dokumen & ID';
      case 'Accessories':
        return 'Aksesori';
      case 'Clothing':
        return 'Pakaian';
      case 'Keys':
        return 'Kunci';
      case 'Bags':
        return 'Tas';
      case 'Others':
        return 'Lainnya';
      default:
        return dbName;
    }
  }

  /// Ikon kategori konsisten berdasarkan nama kategori database atau nama ikon.
  static IconData categoryIcon(String nameOrIcon) {
    final key = nameOrIcon.toLowerCase();
    if (key.contains('electronic') || key.contains('device')) {
      return Icons.devices_rounded;
    }
    if (key.contains('wallet') || key.contains('money')) {
      return Icons.account_balance_wallet_rounded;
    }
    if (key.contains('document') || key.contains('id') || key.contains('badge')) {
      return Icons.badge_rounded;
    }
    if (key.contains('accessor') || key.contains('watch')) {
      return Icons.watch_rounded;
    }
    if (key.contains('cloth') || key.contains('checkroom')) {
      return Icons.checkroom_rounded;
    }
    if (key.contains('key')) {
      return Icons.vpn_key_rounded;
    }
    if (key.contains('bag') || key.contains('backpack')) {
      return Icons.backpack_rounded;
    }
    return Icons.category_rounded;
  }
}
