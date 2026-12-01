/// Model profil pengguna (disinkronkan dengan tabel `profiles`).
class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.fullName,
    this.phone,
    this.avatarUrl,
    this.role = 'user',
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? avatarUrl;
  final String role;
  final DateTime? createdAt;

  bool get isAdmin => role == 'admin';

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : 'Teman';
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? 'Pengguna Kampus',
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      role: json['role'] as String? ?? 'user',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  ProfileModel copyWith({
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? role,
  }) {
    return ProfileModel(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }
}

/// Informasi publik pelapor/pengklaim tanpa nomor telepon.
class PublicProfileModel {
  const PublicProfileModel({
    required this.id,
    required this.fullName,
    this.avatarUrl,
  });

  final String id;
  final String fullName;
  final String? avatarUrl;

  factory PublicProfileModel.fromJson(Map<String, dynamic> json) {
    return PublicProfileModel(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? 'Pengguna Kampus',
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}
