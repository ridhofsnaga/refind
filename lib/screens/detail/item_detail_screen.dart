import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/bottom_sheet_panel.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../core/widgets/skeleton_loader.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/striped_progress_bar.dart';
import '../../models/claim_model.dart';
import '../../models/report_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';
import '../../providers/report_provider.dart';
import '../../repositories/error_mapper.dart';
import '../claim/claim_bottom_sheet.dart';

/// Layar Detail Laporan: foto barang, kartu status lime, privasi kontak, dan panel klaim ungu.
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClaimProvider>().loadItemDetail(widget.reportId);
    });
  }

  Future<void> _reload() async {
    await context.read<ClaimProvider>().loadItemDetail(widget.reportId);
  }

  Future<void> _openClaimSheet(ReportModel report) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ClaimBottomSheet(report: report),
    );
    if (submitted == true && mounted) {
      await _reload();
      if (mounted) {
        context.read<ReportProvider>().loadReports(reset: true);
      }
    }
  }

  Future<void> _markResolved(ReportModel report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai Selesai?'),
        content: const Text(
          'Pastikan barang sudah diserahkan kepada pemilik yang sah. Laporan yang selesai tidak dapat diubah lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tandai Selesai'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await context.read<ReportProvider>().markAsResolved(report.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan ditandai selesai!')),
      );
      await _reload();
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _closeReport(ReportModel report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tutup Laporan?'),
        content: const Text(
          'Laporan yang ditutup tidak lagi menerima pengajuan klaim baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tutup Laporan'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await context.read<ReportProvider>().closeReport(report.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan berhasil ditutup.')),
      );
      await _reload();
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _deleteReport(ReportModel report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: const Text(
          'Laporan dan seluruh data klaim terkait akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await context.read<ReportProvider>().deleteReport(
            report.id,
            imagePath: report.imagePath,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan telah dihapus.')),
      );
      context.pop(true);
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _cancelApprovedClaim(ClaimModel approvedClaim) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Persetujuan Klaim?'),
        content: const Text(
          'Gunakan opsi ini jika serah terima gagal. Status laporan akan kembali Aktif agar dapat diklaim ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Batalkan Persetujuan'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final ok = await context.read<ClaimProvider>().cancelApprovedClaim(
          approvedClaim.id,
          widget.reportId,
        );
    if (!mounted) return;
    if (ok) {
      context.read<ReportProvider>().loadReports(reset: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Persetujuan dibatalkan. Laporan kembali Aktif.'),
        ),
      );
    } else {
      final err = context.read<ClaimProvider>().errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Gagal membatalkan persetujuan klaim.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final claimProv = context.watch<ClaimProvider>();
    final report = claimProv.currentReport;
    final currentUserId = auth.currentUser?.id;
    final isOwner = report != null && currentUserId == report.userId;
    final isAdmin = auth.isAdmin;

    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        bottom: false,
        child: claimProv.isLoading
            ? const Padding(
                padding: EdgeInsets.all(AppConstants.screenPadding),
                child: SkeletonListLoader(itemCount: 4, height: 140),
              )
            : (report == null)
                ? Padding(
                    padding: const EdgeInsets.all(AppConstants.screenPadding),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: () => context.pop(),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surface,
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ErrorState(
                          title: 'Laporan Tidak Tersedia',
                          message: claimProv.errorMessage ??
                              'Laporan mungkin sudah dihapus oleh pelapor atau admin.',
                          onRetry: _reload,
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.lime,
                    onRefresh: _reload,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppConstants.screenPadding,
                              8,
                              AppConstants.screenPadding,
                              20,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Top bar: back, tanggal pill, menu aksi pemilik/admin
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      onPressed: () => context.pop(),
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppColors.surface,
                                        foregroundColor: AppColors.textPrimary,
                                      ),
                                      icon:
                                          const Icon(Icons.arrow_back_rounded),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.calendar_today_outlined,
                                            size: 14,
                                            color: AppColors.lime,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            DateFormatter.formatShort(
                                              report.incidentDate,
                                            ),
                                            style: AppTextStyles.labelSmall(
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isOwner || isAdmin)
                                      PopupMenuButton<String>(
                                        color: AppColors.surfaceElevated,
                                        icon: Container(
                                          width: 42,
                                          height: 42,
                                          decoration: const BoxDecoration(
                                            color: AppColors.surface,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.more_horiz_rounded,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        onSelected: (val) async {
                                          if (val == 'edit') {
                                            final edited =
                                                await context.push<bool>(
                                              AppRoutes.editReport,
                                              extra: report,
                                            );
                                            if (edited == true && mounted) {
                                              _reload();
                                            }
                                          } else if (val == 'resolve') {
                                            _markResolved(report);
                                          } else if (val == 'close') {
                                            _closeReport(report);
                                          } else if (val == 'delete') {
                                            _deleteReport(report);
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          if (isOwner && !report.isResolved)
                                            const PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Ubah Laporan'),
                                            ),
                                          if (isOwner &&
                                              (report.isActive ||
                                                  report.isClaimed))
                                            const PopupMenuItem(
                                              value: 'resolve',
                                              child: Text('Tandai Selesai'),
                                            ),
                                          if ((isOwner || isAdmin) &&
                                              report.isActive)
                                            const PopupMenuItem(
                                              value: 'close',
                                              child: Text('Tutup Laporan'),
                                            ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              'Hapus Laporan',
                                              style: TextStyle(
                                                color: AppColors.danger,
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    else
                                      const SizedBox(width: 42),
                                  ],
                                ),
                                const SizedBox(height: 18),

                                // Badge tipe + judul + status chip
                                Row(
                                  children: [
                                    StatusChip.reportType(report.type),
                                    const SizedBox(width: 8),
                                    StatusChip.reportStatus(report.status),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  report.title,
                                  style: AppTextStyles.displayLarge()
                                      .copyWith(fontSize: 28),
                                ),
                                const SizedBox(height: 16),

                                // Kartu Lime Status & Progres Klaim (mengikuti desain 08)
                                _LimeStatusCard(
                                  report: report,
                                  claims: claimProv.reportClaims,
                                ),
                                const SizedBox(height: 16),

                                // Kartu Foto + Detail 2x2 + Deskripsi
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.06),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (report.imageUrl != null &&
                                          report.imageUrl!.isNotEmpty) ...[
                                        GestureDetector(
                                          onTap: () => _showZoomImage(
                                            context,
                                            report.imageUrl!,
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            child: Stack(
                                              children: [
                                                CachedNetworkImage(
                                                  imageUrl: report.imageUrl!,
                                                  height: 210,
                                                  width: double.infinity,
                                                  fit: BoxFit.cover,
                                                  placeholder: (_, _) =>
                                                      Container(
                                                    height: 210,
                                                    color: AppColors
                                                        .surfaceElevated,
                                                  ),
                                                ),
                                                Positioned(
                                                  bottom: 10,
                                                  left: 10,
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 5,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.midnight
                                                          .withValues(
                                                              alpha: 0.8),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const Icon(
                                                          Icons
                                                              .photo_camera_outlined,
                                                          size: 13,
                                                          color: AppColors.lime,
                                                        ),
                                                        const SizedBox(
                                                            width: 6),
                                                        Text(
                                                          'Ketuk untuk perbesar',
                                                          style: AppTextStyles
                                                              .labelSmall(
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                      ],

                                      // Grid 2x2 info
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _InfoTile(
                                              icon: AppConstants.categoryIcon(
                                                report.category?.name ??
                                                    'Others',
                                              ),
                                              iconColor: AppColors.lime,
                                              label: 'Kategori',
                                              value:
                                                  report.category?.displayName ??
                                                      'Lainnya',
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _InfoTile(
                                              icon: Icons.location_on_outlined,
                                              iconColor:
                                                  const Color(0xFFB79CFF),
                                              label: 'Lokasi',
                                              value: report.location,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _InfoTile(
                                              icon: Icons.access_time_rounded,
                                              iconColor: AppColors.cyan,
                                              label: 'Tanggal',
                                              value: DateFormatter.formatShort(
                                                report.incidentDate,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _InfoTile(
                                              icon: Icons.person_outline_rounded,
                                              iconColor: AppColors.amber,
                                              label: 'Pelapor',
                                              value: report.reporterName ??
                                                  (isOwner
                                                      ? 'Anda'
                                                      : 'Warga Kampus'),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),

                                      // Deskripsi
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.description_outlined,
                                                  size: 16,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  report.isFound
                                                      ? 'Catatan Penemuan'
                                                      : 'Deskripsi & Ciri Barang',
                                                  style: AppTextStyles
                                                      .labelMedium(),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              report.description,
                                              style: AppTextStyles.bodyLarge(),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // Privasi Kontak (PRD 5.5.1)
                                      _ContactPrivacyBox(
                                        contactInfo: report.contactInfo,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Bottom Sheet Ungu berisi daftar klaim & tombol aksi
                          _buildBottomClaimsPanel(
                            context,
                            report: report,
                            claims: claimProv.reportClaims,
                            isOwner: isOwner,
                            isAdmin: isAdmin,
                            currentUserId: currentUserId,
                          ),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildBottomClaimsPanel(
    BuildContext context, {
    required ReportModel report,
    required List<ClaimModel> claims,
    required bool isOwner,
    required bool isAdmin,
    required String? currentUserId,
  }) {
    final pendingClaims = claims.where((c) => c.isPending).toList();
    final approvedClaims = claims.where((c) => c.isApproved).toList();
    final myPendingClaim = claims.any(
      (c) => c.claimantId == currentUserId && c.isPending,
    );
    final myClaims =
        claims.where((c) => c.claimantId == currentUserId).toList();

    return BottomSheetPanel(
      title: isOwner
          ? 'Klaim Masuk (${claims.length})'
          : (isAdmin
              ? 'Moderasi & Klaim (${claims.length})'
              : 'Status & Klaim Barang'),
      subtitle: isOwner ? 'TINJAU KEPEMILIKAN' : 'VERIFIKASI KLAIM',
      onAddPressed: (!isOwner && report.isActive && !myPendingClaim)
          ? () => _openClaimSheet(report)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isOwner) ...[
            if (report.isClaimed) ...[
              PrimaryButton(
                label: 'Tandai Barang Selesai',
                icon: Icons.check_circle_outline_rounded,
                onPressed: () => _markResolved(report),
              ),
              if (approvedClaims.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SecondaryButton(
                    label: 'Batalkan Persetujuan (Serah Terima Gagal)',
                    backgroundColor: AppColors.midnight.withValues(alpha: 0.45),
                    onPressed: () =>
                        _cancelApprovedClaim(approvedClaims.first),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
            if (claims.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'Belum ada pengajuan klaim yang masuk untuk laporan ini.',
                  style: AppTextStyles.bodyMedium(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              )
            else
              ...claims.map((claim) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        final reviewed = await context.push<bool>(
                          AppRoutes.reviewClaimPath(claim.id),
                        );
                        if (reviewed == true && mounted) {
                          _reload();
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.midnight,
                              child: Text(
                                (claim.claimantName?.trim().isNotEmpty == true
                                        ? claim.claimantName!.trim()[0]
                                        : 'P')
                                    .toUpperCase(),
                                style: AppTextStyles.labelMedium(
                                  color: AppColors.lime,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    claim.claimantName ?? 'Pengguna Kampus',
                                    style: AppTextStyles.cardTitle(
                                      color: Colors.white,
                                    ).copyWith(fontSize: 15),
                                  ),
                                  Text(
                                    '${DateFormatter.formatRelative(claim.createdAt)} • ${claim.message}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelSmall(
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusChip.claimStatus(claim.status),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            if (pendingClaims.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Ketuk klaim di atas untuk memeriksa bukti dan menyetujui/menolak.',
                  style: AppTextStyles.labelSmall(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ),
          ] else ...[
            // Tampilan untuk pengguna selain pemilik laporan
            if (myClaims.isNotEmpty) ...[
              ...myClaims.map((c) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.midnight.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Klaim Anda',
                            style: AppTextStyles.labelMedium(
                              color: Colors.white,
                            ),
                          ),
                          StatusChip.claimStatus(c.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.message,
                        style: AppTextStyles.bodyMedium(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                      if (c.reviewerNote != null &&
                          c.reviewerNote!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Catatan Pelapor: ${c.reviewerNote}',
                          style: AppTextStyles.labelSmall(
                            color: AppColors.lime,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
            if (report.isActive && !myPendingClaim)
              PrimaryButton(
                label: 'Ajukan Klaim Barang Ini',
                icon: Icons.north_east_rounded,
                onPressed: () => _openClaimSheet(report),
              )
            else if (myPendingClaim)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Klaim Anda sedang menunggu keputusan pelapor.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMedium(color: Colors.white),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  report.isClaimed
                      ? 'Laporan ini sedang dalam tahap serah terima.'
                      : report.isResolved
                          ? 'Barang pada laporan ini sudah selesai dikembalikan.'
                          : 'Laporan ini sudah ditutup dan tidak menerima klaim.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMedium(color: Colors.white),
                ),
              ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showZoomImage(BuildContext context, String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: InteractiveViewer(
                child: CachedNetworkImage(imageUrl: imageUrl),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.midnight.withValues(alpha: 0.8),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LimeStatusCard extends StatelessWidget {
  const _LimeStatusCard({required this.report, required this.claims});

  final ReportModel report;
  final List<ClaimModel> claims;

  @override
  Widget build(BuildContext context) {
    final progress = report.isResolved
        ? 1.0
        : report.isClaimed
            ? 0.72
            : (claims.isNotEmpty ? 0.42 : 0.2);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STATUS LAPORAN',
                style: AppTextStyles.labelSmall(
                  color: AppColors.inkOnLime.withValues(alpha: 0.75),
                ).copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.8),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.inkOnLime.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${(progress * 100).round()}%',
                  style: AppTextStyles.labelMedium(color: AppColors.inkOnLime),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            report.isResolved
                ? 'Barang Dikembalikan'
                : report.isClaimed
                    ? 'Menunggu Serah Terima'
                    : report.isClosed
                        ? 'Laporan Ditutup'
                        : 'Klaim Masuk: ${report.claimCount}',
            style: AppTextStyles.headlineMedium(color: AppColors.inkOnLime)
                .copyWith(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          StripedProgressBar(progress: progress),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  claims.isNotEmpty
                      ? '${claims.length} pengajuan terverifikasi sistem'
                      : 'Menunggu pencocokan pemilik barang',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall(
                    color: AppColors.inkOnLime.withValues(alpha: 0.8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.inkOnLime.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  report.isActive ? 'Verifikasi Terbuka' : 'Terkunci',
                  style: AppTextStyles.labelSmall(color: AppColors.inkOnLime)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.labelSmall()),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium(color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactPrivacyBox extends StatelessWidget {
  const _ContactPrivacyBox({required this.contactInfo});
  final String? contactInfo;

  @override
  Widget build(BuildContext context) {
    final unlocked = contactInfo != null && contactInfo!.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: unlocked
            ? AppColors.lime.withValues(alpha: 0.14)
            : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked
              ? AppColors.lime.withValues(alpha: 0.4)
              : Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Icon(
            unlocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
            color: unlocked ? AppColors.lime : AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unlocked ? 'Kontak Pelapor Terbuka' : 'Kontak Dilindungi',
                  style: AppTextStyles.labelMedium(
                    color: unlocked ? AppColors.lime : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  unlocked
                      ? contactInfo!
                      : 'Kontak hanya terbuka untuk pelapor, admin, dan pengklaim yang disetujui.',
                  style: AppTextStyles.bodyMedium(
                    color: unlocked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (unlocked)
            IconButton(
              tooltip: 'Salin kontak',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: contactInfo!));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Kontak disalin ke papan klip.')),
                );
              },
              icon: const Icon(Icons.copy_rounded, color: AppColors.lime),
            ),
        ],
      ),
    );
  }
}
