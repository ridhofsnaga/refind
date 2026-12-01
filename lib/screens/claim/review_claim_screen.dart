import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/input_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../core/widgets/skeleton_loader.dart';
import '../../core/widgets/status_chip.dart';
import '../../providers/claim_provider.dart';

/// Layar Review Klaim bagi pelapor untuk menyetujui atau menolak pengajuan klaim.
class ReviewClaimScreen extends StatefulWidget {
  const ReviewClaimScreen({super.key, required this.claimId});

  final String claimId;

  @override
  State<ReviewClaimScreen> createState() => _ReviewClaimScreenState();
}

class _ReviewClaimScreenState extends State<ReviewClaimScreen> {
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ClaimProvider>().loadClaimDetail(widget.claimId);
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    final prov = context.read<ClaimProvider>();
    final ok = await prov.approveClaim(
      widget.claimId,
      note: _noteController.text,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Klaim disetujui! Kontak Anda kini terbuka untuk pengklaim.',
          ),
        ),
      );
      context.pop(true);
    }
  }

  Future<void> _reject() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Klaim Ini?'),
        content: const Text(
          'Pengklaim akan menerima notifikasi bahwa klaimnya ditolak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tolak Klaim'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final prov = context.read<ClaimProvider>();
    final ok = await prov.rejectClaim(
      widget.claimId,
      note: _noteController.text,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Klaim telah ditolak.')),
      );
      context.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ClaimProvider>();
    final claim = prov.selectedClaim;

    return Scaffold(
      backgroundColor: AppColors.midnight,
      appBar: AppBar(
        title: Text('Tinjau Klaim', style: AppTextStyles.headlineMedium()),
      ),
      body: SafeArea(
        child: prov.isLoadingClaim
            ? const Padding(
                padding: EdgeInsets.all(AppConstants.screenPadding),
                child: SkeletonListLoader(itemCount: 3, height: 130),
              )
            : (claim == null)
                ? Padding(
                    padding: const EdgeInsets.all(AppConstants.screenPadding),
                    child: ErrorState(
                      message:
                          prov.errorMessage ?? 'Data klaim tidak ditemukan.',
                      onRetry: () => prov.loadClaimDetail(widget.claimId),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(AppConstants.screenPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Ringkasan barang milik pelapor
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.lime.withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.inventory_2_rounded,
                                  color: AppColors.lime,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'LAPORAN ANDA',
                                      style: AppTextStyles.labelSmall(
                                        color: AppColors.lime,
                                      ),
                                    ),
                                    Text(
                                      claim.reportTitle ?? 'Barang Laporan',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.cardTitle(),
                                    ),
                                    if (claim.reportLocation != null)
                                      Text(
                                        claim.reportLocation!,
                                        style: AppTextStyles.labelSmall(),
                                      ),
                                  ],
                                ),
                              ),
                              StatusChip.claimStatus(claim.status),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Kartu pengklaim + bukti kepemilikan (gradien ungu sesuai desain 11)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppColors.violet, AppColors.violetDeep],
                            ),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: AppColors.surface,
                                    backgroundImage: (claim.claimantAvatarUrl !=
                                                null &&
                                            claim.claimantAvatarUrl!.isNotEmpty)
                                        ? CachedNetworkImageProvider(
                                            claim.claimantAvatarUrl!,
                                          )
                                        : null,
                                    child: (claim.claimantAvatarUrl == null ||
                                            claim.claimantAvatarUrl!.isEmpty)
                                        ? Text(
                                            (claim.claimantName?.trim().isNotEmpty ==
                                                        true
                                                    ? claim.claimantName!
                                                        .trim()[0]
                                                    : 'P')
                                                .toUpperCase(),
                                            style: AppTextStyles.headlineMedium(
                                              color: AppColors.lime,
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          claim.claimantName ??
                                              'Pengguna Kampus',
                                          style: AppTextStyles.headlineMedium(
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          DateFormatter.formatRelative(
                                            claim.createdAt,
                                          ),
                                          style: AppTextStyles.labelSmall(
                                            color: Colors.white
                                                .withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusChip.claimStatus(claim.status),
                                ],
                              ),
                              const SizedBox(height: 18),

                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.midnight.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.verified_user_outlined,
                                          size: 16,
                                          color: AppColors.lime,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Bukti Kepemilikan yang Diajukan',
                                          style: AppTextStyles.labelMedium(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '“${claim.message}”',
                                      style: AppTextStyles.bodyLarge(
                                        color: Colors.white,
                                      ),
                                    ),
                                    if (claim.proofImageUrl != null) ...[
                                      const SizedBox(height: 14),
                                      Text(
                                        'LAMPIRAN FOTO BUKTI',
                                        style: AppTextStyles.labelSmall(
                                          color: Colors.white
                                              .withValues(alpha: 0.75),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: CachedNetworkImage(
                                          imageUrl: claim.proofImageUrl!,
                                          height: 180,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (claim.isPending) ...[
                          AppInputField(
                            label: 'Catatan untuk Pengklaim',
                            trailingLabel: 'OPSIONAL',
                            controller: _noteController,
                            hintText:
                                'Contoh: Bisa ketemu di Gazebo Perpustakaan jam 15.00 WIB...',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.lock_outline_rounded,
                                  color: AppColors.lime,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Kontak Anda hanya terbuka untuk pengklaim setelah Anda menekan tombol Setujui.',
                                    style: AppTextStyles.labelSmall(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (prov.errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              prov.errorMessage!,
                              style: AppTextStyles.bodyMedium(
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: SecondaryButton(
                                  label: 'Tolak Klaim',
                                  icon: Icons.close_rounded,
                                  height: 56,
                                  backgroundColor:
                                      AppColors.danger.withValues(alpha: 0.18),
                                  foregroundColor: AppColors.danger,
                                  onPressed:
                                      prov.isSubmitting ? null : _reject,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 6,
                                child: PrimaryButton(
                                  label: 'Setujui & Hubungi',
                                  icon: Icons.north_east_rounded,
                                  isLoading: prov.isSubmitting,
                                  onPressed: _approve,
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Status Keputusan',
                                  style: AppTextStyles.labelMedium(),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  claim.isApproved
                                      ? 'Klaim ini telah disetujui. Silakan berkoordinasi untuk serah terima barang.'
                                      : 'Klaim ini telah ditolak.',
                                  style: AppTextStyles.bodyMedium(),
                                ),
                                if (claim.reviewerNote != null &&
                                    claim.reviewerNote!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Catatan: ${claim.reviewerNote}',
                                    style: AppTextStyles.bodyMedium(
                                      color: AppColors.lime,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }
}
