import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/category_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/skeleton_loader.dart';
import '../../core/widgets/stat_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/report_model.dart';
import '../../providers/admin_provider.dart';

/// Layar Admin Moderation Hub: pantau semua laporan (termasuk Closed), klaim, dan pengguna.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _searchController = TextEditingController();
  int _selectedTab = 0; // 0 = Laporan, 1 = Klaim, 2 = Pengguna

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final prov = context.read<AdminProvider>();
      _searchController.text = prov.searchQuery;
      prov.loadModerationData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _closeReport(ReportModel report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tutup Laporan?'),
        content: Text('Tutup laporan "${report.title}" oleh moderator?'),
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

    final ok = await context.read<AdminProvider>().closeReport(report.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Laporan berhasil ditutup.'
              : (context.read<AdminProvider>().errorMessage ??
                  'Gagal menutup laporan.'),
        ),
      ),
    );
  }

  Future<void> _deleteReport(ReportModel report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: Text(
          'Hapus permanen laporan "${report.title}"? Tindakan ini tidak bisa dibatalkan.',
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

    final ok = await context.read<AdminProvider>().deleteReport(
          report.id,
          imagePath: report.imagePath,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Laporan dihapus oleh admin.'
              : (context.read<AdminProvider>().errorMessage ??
                  'Gagal menghapus laporan.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminProvider>();

    return Scaffold(
      backgroundColor: AppColors.midnight,
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                'Moderasi Kampus',
                style: AppTextStyles.headlineMedium(),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.violet,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'ADMIN',
                style: AppTextStyles.labelSmall(color: Colors.white)
                    .copyWith(fontWeight: FontWeight.w700, fontSize: 10),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => prov.loadModerationData(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.lime,
          onRefresh: () => prov.loadModerationData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppConstants.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 3 Stat cards
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Laporan',
                        value: '${prov.totalReports}',
                        subtitle: 'Semua status',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        title: 'Selesai',
                        value: '${prov.resolvedReports}',
                        subtitle: 'Barang kembali',
                        isViolet: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        title: 'Pengguna',
                        value: '${prov.totalUsers}',
                        subtitle: 'Akun aktif',
                        isSurface: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                SegmentedControl<int>(
                  selectedValue: _selectedTab,
                  items: [
                    (
                      value: 0,
                      label: 'Laporan (${prov.reports.length})',
                      icon: null,
                    ),
                    (
                      value: 1,
                      label: 'Klaim (${prov.claims.length})',
                      icon: null,
                    ),
                    (
                      value: 2,
                      label: 'Pengguna (${prov.users.length})',
                      icon: null,
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedTab = val),
                ),
                const SizedBox(height: 14),

                if (_selectedTab == 0) ...[
                  TextField(
                    controller: _searchController,
                    onSubmitted: (val) => prov.setFilter(search: val),
                    style: AppTextStyles.bodyLarge(),
                    decoration: InputDecoration(
                      hintText: 'Cari nama barang...',
                      hintStyle: AppTextStyles.bodyMedium(),
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.lime,
                      ),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            prov.setFilter(search: _searchController.text),
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final item in [
                          (val: 'all', label: 'Semua'),
                          (val: 'active', label: 'Aktif'),
                          (val: 'claimed', label: 'Diklaim'),
                          (val: 'resolved', label: 'Selesai'),
                          (val: 'closed', label: 'Ditutup'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: CategoryChip(
                              label: item.label,
                              isSelected: prov.statusFilter == item.val,
                              useLimeWhenSelected: true,
                              onTap: () => prov.setFilter(status: item.val),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (prov.isLoading)
                  const SkeletonListLoader(itemCount: 4, height: 115)
                else if (prov.errorMessage != null)
                  ErrorState(
                    message: prov.errorMessage!,
                    onRetry: () => prov.loadModerationData(),
                  )
                else if (_selectedTab == 0)
                  _buildReportsModeration(prov)
                else if (_selectedTab == 1)
                  _buildClaimsList(prov)
                else
                  _buildUsersList(prov),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportsModeration(AdminProvider prov) {
    if (prov.reports.isEmpty) {
      return const EmptyState(
        title: 'Tidak Ada Laporan',
        message: 'Belum ada laporan yang cocok dengan filter status saat ini.',
      );
    }

    return Column(
      children: prov.reports.map((report) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () =>
                    context.push(AppRoutes.itemDetailPath(report.id)),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: report.imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: report.imageUrl!,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: AppColors.surfaceElevated,
                                child: const Icon(
                                  Icons.inventory_2_outlined,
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
                          Text(
                            report.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardTitle(),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${report.location} • ${report.reporterName ?? 'Pengguna'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall(),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              StatusChip.reportType(report.type),
                              StatusChip.reportStatus(report.status),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!report.isClosed)
                    OutlinedButton.icon(
                      onPressed: () => _closeReport(report),
                      icon: const Icon(Icons.lock_outline_rounded, size: 16),
                      label: const Text('Tutup'),
                    ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          AppColors.danger.withValues(alpha: 0.18),
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: () => _deleteReport(report),
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: const Text('Hapus'),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildClaimsList(AdminProvider prov) {
    if (prov.claims.isEmpty) {
      return const EmptyState(
        title: 'Belum Ada Klaim',
        message: 'Belum ada pengajuan klaim yang tercatat.',
      );
    }

    return Column(
      children: prov.claims.map((c) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: InkWell(
            onTap: () => context.push(AppRoutes.itemDetailPath(c.reportId)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        c.reportTitle ?? 'Laporan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle(),
                      ),
                    ),
                    StatusChip.claimStatus(c.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Pengklaim: ${c.claimantName ?? 'Pengguna'} • ${DateFormatter.formatRelative(c.createdAt)}',
                  style: AppTextStyles.labelSmall(),
                ),
                const SizedBox(height: 6),
                Text(
                  c.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium(),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildUsersList(AdminProvider prov) {
    if (prov.users.isEmpty) {
      return const EmptyState(
        title: 'Belum Ada Pengguna',
        message: 'Belum ada pengguna yang terdaftar.',
      );
    }

    return Column(
      children: prov.users.map((u) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.surfaceElevated,
                child: Text(
                  u.firstName[0].toUpperCase(),
                  style: AppTextStyles.headlineMedium(color: AppColors.lime),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.fullName, style: AppTextStyles.cardTitle()),
                    Text(
                      u.phone?.isNotEmpty == true ? u.phone! : 'Tanpa nomor HP',
                      style: AppTextStyles.labelSmall(),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: u.isAdmin ? 'Admin' : 'Pengguna',
                color: u.isAdmin ? AppColors.lime : AppColors.cyan,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
