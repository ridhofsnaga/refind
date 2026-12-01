import 'category_model.dart';

/// Model laporan barang hilang atau ditemukan (tabel `reports`).
class ReportModel {
  const ReportModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.type,
    required this.location,
    required this.incidentDate,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.imagePath,
    this.imageUrl,
    this.resolvedAt,
    this.category,
    this.reporterName,
    this.reporterAvatarUrl,
    this.contactInfo,
    this.claimCount = 0,
    this.pendingClaimCount = 0,
  });

  final String id;
  final String userId;
  final int categoryId;
  final String title;
  final String description;
  final String? imagePath;
  final String? imageUrl;
  final String type; // 'lost' | 'found'
  final String location;
  final DateTime incidentDate;
  final String status; // 'active' | 'claimed' | 'resolved' | 'closed'
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final CategoryModel? category;
  final String? reporterName;
  final String? reporterAvatarUrl;
  final String? contactInfo;
  final int claimCount;
  final int pendingClaimCount;

  bool get isLost => type == 'lost';
  bool get isFound => type == 'found';
  bool get isActive => status == 'active';
  bool get isClaimed => status == 'claimed';
  bool get isResolved => status == 'resolved';
  bool get isClosed => status == 'closed';

  /// Progres laporan 0.0 - 1.0 untuk cincin progres di My Reports.
  double get progressValue {
    switch (status) {
      case 'resolved':
        return 1.0;
      case 'claimed':
        return 0.7;
      case 'active':
        return pendingClaimCount > 0 ? 0.4 : 0.2;
      case 'closed':
      default:
        return 0.0;
    }
  }

  factory ReportModel.fromJson(
    Map<String, dynamic> json, {
    String? imageUrl,
    String? reporterName,
    String? reporterAvatarUrl,
    String? contactInfo,
    int claimCount = 0,
    int pendingClaimCount = 0,
  }) {
    CategoryModel? cat;
    if (json['categories'] is Map<String, dynamic>) {
      cat = CategoryModel.fromJson(json['categories'] as Map<String, dynamic>);
    }

    return ReportModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      categoryId: (json['category_id'] as num).toInt(),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      imagePath: json['image_path'] as String?,
      imageUrl: imageUrl,
      type: json['type'] as String? ?? 'lost',
      location: json['location'] as String? ?? '',
      incidentDate: DateTime.parse(json['incident_date'] as String),
      status: json['status'] as String? ?? 'active',
      resolvedAt: json['resolved_at'] != null
          ? DateTime.tryParse(json['resolved_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      category: cat,
      reporterName: reporterName,
      reporterAvatarUrl: reporterAvatarUrl,
      contactInfo: contactInfo,
      claimCount: claimCount,
      pendingClaimCount: pendingClaimCount,
    );
  }

  ReportModel copyWith({
    String? status,
    String? contactInfo,
    String? reporterName,
    String? reporterAvatarUrl,
    int? claimCount,
    int? pendingClaimCount,
  }) {
    return ReportModel(
      id: id,
      userId: userId,
      categoryId: categoryId,
      title: title,
      description: description,
      imagePath: imagePath,
      imageUrl: imageUrl,
      type: type,
      location: location,
      incidentDate: incidentDate,
      status: status ?? this.status,
      resolvedAt: resolvedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      category: category,
      reporterName: reporterName ?? this.reporterName,
      reporterAvatarUrl: reporterAvatarUrl ?? this.reporterAvatarUrl,
      contactInfo: contactInfo ?? this.contactInfo,
      claimCount: claimCount ?? this.claimCount,
      pendingClaimCount: pendingClaimCount ?? this.pendingClaimCount,
    );
  }
}
