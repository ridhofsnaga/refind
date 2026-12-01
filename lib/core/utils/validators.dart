/// Kumpulan validator form sesuai aturan validasi PRD Bagian 5.1, 5.3, dan 5.5.
class AppValidators {
  AppValidators._();

  static final RegExp _emailRegex = RegExp(r'^[\w\.\-+]+@([\w\-]+\.)+[\w\-]{2,}$');
  static final RegExp _indoPhoneRegex = RegExp(r'^(08|\+628|628)[0-9\-\s]{7,15}$');

  static String? fullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Nama lengkap wajib diisi.';
    if (trimmed.length < 3) return 'Nama lengkap minimal 3 karakter.';
    if (trimmed.length > 60) return 'Nama lengkap maksimal 60 karakter.';
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email wajib diisi.';
    if (!_emailRegex.hasMatch(trimmed)) return 'Format email tidak valid.';
    return null;
  }

  static String? password(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Kata sandi wajib diisi.';
    if (raw.length < 8) return 'Kata sandi minimal 8 karakter.';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Konfirmasi kata sandi wajib diisi.';
    if (value != password) return 'Kata sandi tidak cocok.';
    return null;
  }

  static String? optionalPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final normalized = trimmed.replaceAll(RegExp(r'[\s\-]'), '');
    if (!_indoPhoneRegex.hasMatch(normalized)) {
      return 'Format nomor telepon Indonesia tidak valid (cth: 081234567890).';
    }
    return null;
  }

  static String? itemTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Nama barang wajib diisi.';
    if (trimmed.length < 3) return 'Nama barang minimal 3 karakter.';
    if (trimmed.length > 80) return 'Nama barang maksimal 80 karakter.';
    return null;
  }

  static String? itemDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Deskripsi barang wajib diisi.';
    if (trimmed.length < 10) return 'Deskripsi minimal 10 karakter.';
    if (trimmed.length > 500) return 'Deskripsi maksimal 500 karakter.';
    return null;
  }

  static String? location(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Lokasi kejadian wajib diisi.';
    if (trimmed.length < 3) return 'Lokasi minimal 3 karakter.';
    if (trimmed.length > 100) return 'Lokasi maksimal 100 karakter.';
    return null;
  }

  static String? contactInfo(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Kontak pelapor wajib diisi.';
    if (trimmed.length > 100) return 'Kontak maksimal 100 karakter.';
    final isEmail = _emailRegex.hasMatch(trimmed);
    final normalizedPhone = trimmed.replaceAll(RegExp(r'[\s\-]'), '');
    final isPhone = _indoPhoneRegex.hasMatch(normalizedPhone);
    if (!isEmail && !isPhone) {
      return 'Masukkan email atau nomor telepon Indonesia yang valid.';
    }
    return null;
  }

  static String? claimMessage(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Bukti kepemilikan wajib diisi.';
    if (trimmed.length < 20) {
      return 'Jelaskan bukti kepemilikan minimal 20 karakter.';
    }
    if (trimmed.length > 500) return 'Bukti maksimal 500 karakter.';
    return null;
  }
}
