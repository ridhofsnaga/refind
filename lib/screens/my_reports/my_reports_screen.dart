import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/skeleton_loader.dart';
import '../../core/widgets/stat_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/claim_model.dart';
import '../../models/report_model.dart';
import '../../providers/my_reports_provider.dart';
import '../../providers/report_provider.dart';
import '../../repositories/error_mapper.dart';

/// Layar Laporan Saya dengan statistik bento, tab Laporan Saya & Klaim Saya, dan cincin progres.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  int _selectedTab = 0; // 0 = Laporan Saya, 1 = Klaim Saya

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MyReportsProvider>().loadAll();
    });
  }

  Future<void> _reload() async {
    await context.read<MyReportsProvider>().loadAll();
  }

  Future<void> _confirmDelete(ReportModel report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: Text('Yakin ingin menghapus "${report.title}"?'),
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
      await context
          .read<ReportProvider>()
          .deleteReport(report.id, imagePath: report.imagePath);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan berhasil dihapus.')),
      );
      await _reload();
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _markResolved(ReportModel report) async {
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

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<MyReportsProvider>();
    final resolvedPct = prov.totalReports == 0
        ? 0
        : ((prov.resolvedCount / prov.totalReports) * 100).round();

    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.lime,
          onRefresh: _reload,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenPadding,
              14,
              AppConstants.screenPadding,
              110,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.lime,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'AKTIVITAS PENGGUNA',
                      style: AppTextStyles.labelSmall(
                        color: AppColors.textSecondary,
                      ).copyWith(letterSpacing: 1.0),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Laporan Saya',
                  style: AppTextStyles.displayLarge().copyWith(fontSize: 32),
                ),
                const SizedBox(height: 18),

                // 2 Kartu Statistik Bento
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Total Laporan',
                        value: '${prov.totalReports}',
                        subtitle:
                            '${prov.activeCount} aktif • ${prov.resolvedCount} selesai',
                        icon: Icons.trending_up_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'Selesai',
                        value: '${prov.resolvedCount}',
                        subtitle: '$resolvedPct% barang kembali',
                        isViolet: true,
                        trailing: CircularPercentIndicator(
                          radius: 17,
                          lineWidth: 3.5,
                          percent: prov.totalReports == 0
                              ? 0
                              : (prov.resolvedCount / prov.totalReports)
                                  .clamp(0.0, 1.0),
                          progressColor: AppColors.lime,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          center: const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppColors.lime,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Segmented Tab: Laporan Saya | Klaim Saya
                SegmentedControl<int>(
                  selectedValue: _selectedTab,
                  items: [
                    (
                      value: 0,
                      label: 'Laporan Saya (${prov.myReports.length})',
                      icon: Icons.inventory_2_outlined,
                    ),
                    (
                      value: 1,
                      label: 'Klaim Saya (${prov.myClaims.length})',
                      icon: Icons.verified_outlined,
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedTab = val),
                ),
                const SizedBox(height: 18),

                if (prov.isLoading)
                  const SkeletonListLoader(itemCount: 3, height: 130)
                else if (prov.errorMessage != null)
                  ErrorState(
                    message: prov.errorMessage!,
                    onRetry: _reload,
                  )
                else if (_selectedTab == 0)
                  _buildReportsList(prov.myReports)
                else
                  _buildClaimsList(prov.myClaims),

                const SizedBox(height: 18),
                // Kartu CTA Buat Laporan Baru
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.06)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.violet.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: Color(0xFFB79CFF),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Ada barang lain yang tertinggal?',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.headlineMedium(),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Komunitas kampus siap membantu menemukan barang dengan cepat.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMedium(),
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: 'Buat Laporan Baru',
                        icon: Icons.add_rounded,
                        onPressed: () async {
                          final created =
                              await context.push<bool>(AppRoutes.createReport);
                          if (created == true && mounted) {
                            _reload();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportsList(List<ReportModel> reports) {
    if (reports.isEmpty) {
      return EmptyState(
        title: 'Belum Ada Laporan',
        message: 'Anda belum pernah membuat laporan barang hilang atau temuan.',
        icon: Icons.inventory_2_outlined,
        actionLabel: 'Buat Laporan',
        onAction: () async {
          final created = await context.push<bool>(AppRoutes.createReport);
          if (created == true && mounted) _reload();
        },
      );
    }

    return Column(
      children: reports.map((report) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () async {
              await context.push(AppRoutes.itemDetailPath(report.id));
              if (mounted) _reload();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: report.imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: report.imageUrl!,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: AppColors.surfaceElevated,
                                child: Icon(
                                  AppConstants.categoryIcon(
                                    report.category?.name ?? 'Others',
                                  ),
                                  color: AppColors.lime,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              StatusChip.reportType(report.type),
                              StatusChip.reportStatus(report.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            report.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardTitle(),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${DateFormatter.formatShort(report.incidentDate)} • ${report.location}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      children: [
                        CircularPercentIndicator(
                          radius: 18,
                          lineWidth: 3.5,
                          percent: report.progressValue,
                          progressColor: report.isResolved
                              ? AppColors.lime
                              : AppColors.violet,
                          backgroundColor: AppColors.surfaceElevated,
                          center: Icon(
                            report.isResolved
                                ? Icons.check_rounded
                                : Icons.more_horiz_rounded,
                            size: 14,
                            color: report.isResolved
                                ? AppColors.lime
                                : AppColors.textSecondary,
                          ),
                        ),
                        PopupMenuButton<String>(
                          color: AppColors.surfaceElevated,
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          onSelected: (val) async {
                            if (val == 'edit') {
                              final edited = await context.push<bool>(
                                AppRoutes.editReport,
                                extra: report,
                              );
                              if (edited == true && mounted) _reload();
                            } else if (val == 'resolve') {
                              _markResolved(report);
                            } else if (val == 'delete') {
                              _confirmDelete(report);
                            }
                          },
                          itemBuilder: (_) => [
                            if (!report.isResolved)
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Ubah Laporan'),
                              ),
                            if (report.isActive || report.isClaimed)
                              const PopupMenuItem(
                                value: 'resolve',
                                child: Text('Tandai Selesai'),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Hapus Laporan',
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                if (report.pendingClaimCount > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          size: 16,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${report.pendingClaimCount} pengajuan klaim menunggu verifikasi!',
                            style: AppTextStyles.labelSmall(
                              color: AppColors.danger,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () async {
                              await context.push(
                                AppRoutes.itemDetailPath(report.id),
                              );
                              if (mounted) _reload();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Review Klaim',
                                    style: AppTextStyles.labelMedium(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                      color: AppColors.lime,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: AppColors.inkOnLime,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (!report.isResolved) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () async {
                            final edited = await context.push<bool>(
                              AppRoutes.editReport,
                              extra: report,
                            );
                            if (edited == true && mounted) _reload();
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceElevated,
                          ),
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildClaimsList(List<ClaimModel> claims) {
    if (claims.isEmpty) {
      return EmptyState(
        title: 'Belum Ada Pengajuan Klaim',
        message:
            'Klaim yang Anda ajukan pada laporan pengguna lain akan muncul di sini.',
        icon: Icons.verified_outlined,
        actionLabel: 'Jelajahi Beranda',
        onAction: () => context.go(AppRoutes.home),
      );
    }

    return Column(
      children: claims.map((claim) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => context.push(AppRoutes.itemDetailPath(claim.reportId)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        claim.reportTitle ?? 'Laporan Barang',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip.claimStatus(claim.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${claim.reportLocation ?? '-'} • ${DateFormatter.formatRelative(claim.createdAt)}',
                  style: AppTextStyles.labelSmall(),
                ),
                const SizedBox(height: 10),
                Text(
                  claim.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium(),
                ),
                if (claim.reviewerNote != null &&
                    claim.reviewerNote!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Catatan pelapor: ${claim.reviewerNote}',
                    style: AppTextStyles.labelSmall(color: AppColors.amber),
                  ),
                ],
                if (claim.isApproved &&
                    claim.unlockedContactInfo != null &&
                    claim.unlockedContactInfo!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lime.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_open_rounded,
                          size: 16,
                          color: AppColors.lime,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kontak: ${claim.unlockedContactInfo}',
                            style: AppTextStyles.labelMedium(
                              color: AppColors.lime,
                            ),
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.copy_rounded,
                            size: 16,
                            color: AppColors.lime,
                          ),
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: claim.unlockedContactInfo!),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Kontak disalin ke papan klip.'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
