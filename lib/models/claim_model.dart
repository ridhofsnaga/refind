/// Model klaim kepemilikan barang (tabel `claims`).
class ClaimModel {
  const ClaimModel({
    required this.id,
    required this.reportId,
    required this.claimantId,
    required this.message,
    required this.status,
    required this.createdAt,
    this.proofImagePath,
    this.proofImageUrl,
    this.reviewerNote,
    this.reviewedAt,
    this.claimantName,
    this.claimantAvatarUrl,
    this.reportTitle,
    this.reportType,
    this.reportStatus,
    this.reportLocation,
    this.reportImageUrl,
    this.unlockedContactInfo,
  });

  final String id;
  final String reportId;
  final String claimantId;
  final String message;
  final String? proofImagePath;
  final String? proofImageUrl;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String? reviewerNote;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? claimantName;
  final String? claimantAvatarUrl;

  // Info laporan terkait untuk tampilan tab Klaim Saya & Review Klaim
  final String? reportTitle;
  final String? reportType;
  final String? reportStatus;
  final String? reportLocation;
  final String? reportImageUrl;
  final String? unlockedContactInfo;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  factory ClaimModel.fromJson(
    Map<String, dynamic> json, {
    String? proofImageUrl,
    String? claimantName,
    String? claimantAvatarUrl,
    String? reportImageUrl,
    String? unlockedContactInfo,
  }) {
    final reportData = json['reports'] as Map<String, dynamic>?;
    return ClaimModel(
      id: json['id'] as String,
      reportId: json['report_id'] as String,
      claimantId: json['claimant_id'] as String,
      message: json['message'] as String? ?? '',
      proofImagePath: json['proof_image_path'] as String?,
      proofImageUrl: proofImageUrl,
      status: json['status'] as String? ?? 'pending',
      reviewerNote: json['reviewer_note'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.tryParse(json['reviewed_at'] as String)
          : null,
      claimantName: claimantName,
      claimantAvatarUrl: claimantAvatarUrl,
      reportTitle: reportData?['title'] as String?,
      reportType: reportData?['type'] as String?,
      reportStatus: reportData?['status'] as String?,
      reportLocation: reportData?['location'] as String?,
      reportImageUrl: reportImageUrl,
      unlockedContactInfo: unlockedContactInfo,
    );
  }
}
