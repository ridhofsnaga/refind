import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/secondary_button.dart';
import '../../core/widgets/skeleton_loader.dart';
import '../../core/widgets/stat_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import 'edit_profile_sheet.dart';

/// Layar Profil Pengguna dengan kartu hero lime, statistik, menu Admin (jika admin), dan logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileProvider>().loadProfileAndStats();
    });
  }

  Future<void> _reload() async {
    await context.read<ProfileProvider>().loadProfileAndStats();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk melihat dan mengelola laporan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await context.read<AuthProvider>().signOut();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  void _showGuideDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kode Etik & Panduan ReFind'),
        content: const Text(
          '1. Laporkan barang hilang atau temuan dengan jujur.\n'
          '2. Untuk barang temuan, jangan mencantumkan ciri rahasia agar pemilik asli dapat memverifikasinya.\n'
          '3. Lakukan serah terima di area kampus yang aman dan ramai.\n'
          '4. Tandai laporan Selesai setelah barang kembali ke pemiliknya.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final prov = context.watch<ProfileProvider>();
    final profile = prov.profile ?? auth.profile;
    final email = auth.currentUser?.email ?? '-';
    final resolvedPct = prov.totalReports == 0
        ? 0
        : ((prov.resolvedReports / prov.totalReports) * 100).round();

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
                Text(
                  'AKUN KAMPUS',
                  style: AppTextStyles.labelSmall(
                    color: AppColors.textSecondary,
                  ).copyWith(letterSpacing: 1.0),
                ),
                const SizedBox(height: 4),
                Text(
                  'Profil Saya',
                  style: AppTextStyles.displayLarge().copyWith(fontSize: 32),
                ),
                const SizedBox(height: 18),

                if (prov.isLoading && profile == null)
                  const SkeletonListLoader(itemCount: 3, height: 140)
                else if (prov.errorMessage != null && profile == null)
                  ErrorState(
                    message: prov.errorMessage!,
                    onRetry: _reload,
                  )
                else if (profile != null) ...[
                  // Kartu Hero Lime
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 36,
                                  backgroundColor: AppColors.inkOnLime,
                                  backgroundImage: (profile.avatarUrl != null &&
                                          profile.avatarUrl!.isNotEmpty)
                                      ? CachedNetworkImageProvider(
                                          profile.avatarUrl!,
                                        )
                                      : null,
                                  child: (profile.avatarUrl == null ||
                                          profile.avatarUrl!.isEmpty)
                                      ? Text(
                                          profile.firstName[0].toUpperCase(),
                                          style: AppTextStyles.displayLarge(
                                            color: AppColors.lime,
                                          ).copyWith(fontSize: 28),
                                        )
                                      : null,
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: const BoxDecoration(
                                      color: AppColors.inkOnLime,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.verified_rounded,
                                      size: 14,
                                      color: AppColors.cyan,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.inkOnLime,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    profile.isAdmin
                                        ? Icons.admin_panel_settings_rounded
                                        : Icons.star_rounded,
                                    size: 15,
                                    color: AppColors.lime,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    profile.isAdmin
                                        ? 'Moderator Admin'
                                        : 'Civitas Kampus',
                                    style: AppTextStyles.labelSmall(
                                      color: AppColors.lime,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          profile.fullName,
                          style: AppTextStyles.displayLarge(
                            color: AppColors.inkOnLime,
                          ).copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: AppTextStyles.bodyMedium(
                            color: AppColors.inkOnLime.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SecondaryButton(
                          label: 'Edit Profil',
                          icon: Icons.edit_outlined,
                          height: 44,
                          backgroundColor: AppColors.inkOnLime,
                          foregroundColor: Colors.white,
                          onPressed: () async {
                            final updated = await showModalBottomSheet<bool>(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) =>
                                  EditProfileSheet(profile: profile),
                            );
                            if (updated == true && mounted) {
                              _reload();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2 Kartu Statistik
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: 'Laporan',
                          value: '${prov.totalReports}',
                          subtitle: '${prov.activeReports} sedang aktif',
                          icon: Icons.campaign_outlined,
                          isSurface: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          title: 'Selesai',
                          value: '${prov.resolvedReports}',
                          subtitle: 'Tingkat sukses $resolvedPct%',
                          icon: Icons.volunteer_activism_outlined,
                          isViolet: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Menu Pengaturan & Admin
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Column(
                      children: [
                        if (profile.isAdmin) ...[
                          _ProfileMenuItem(
                            icon: Icons.admin_panel_settings_outlined,
                            iconBg: AppColors.lime.withValues(alpha: 0.16),
                            iconColor: AppColors.lime,
                            title: 'Panel Admin & Moderasi',
                            subtitle: 'Kelola seluruh laporan, klaim, dan pengguna',
                            onTap: () => context.push(AppRoutes.admin),
                          ),
                          _divider(),
                        ],
                        _ProfileMenuItem(
                          icon: Icons.badge_outlined,
                          iconBg: AppColors.violet.withValues(alpha: 0.2),
                          iconColor: const Color(0xFFB79CFF),
                          title: 'Email Akun',
                          subtitle: email,
                          showChevron: false,
                        ),
                        _divider(),
                        _ProfileMenuItem(
                          icon: Icons.phone_outlined,
                          iconBg: AppColors.cyan.withValues(alpha: 0.16),
                          iconColor: AppColors.cyan,
                          title: 'Kontak Telepon / WhatsApp',
                          subtitle: (profile.phone?.isNotEmpty ?? false)
                              ? profile.phone!
                              : 'Belum diatur (ketuk untuk ubah)',
                          onTap: () async {
                            await showModalBottomSheet<bool>(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) =>
                                  EditProfileSheet(profile: profile),
                            );
                          },
                        ),
                        _divider(),
                        _ProfileMenuItem(
                          icon: Icons.help_outline_rounded,
                          iconBg: AppColors.surfaceElevated,
                          iconColor: AppColors.textSecondary,
                          title: 'Pusat Bantuan & Kode Etik',
                          subtitle: 'Aturan kejujuran & panduan serah terima',
                          onTap: _showGuideDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Tombol Keluar
                  SizedBox(
                    width: double.infinity,
                    child: SecondaryButton(
                      label: 'Keluar dari Akun',
                      icon: Icons.logout_rounded,
                      height: 54,
                      backgroundColor:
                          AppColors.danger.withValues(alpha: 0.16),
                      foregroundColor: AppColors.danger,
                      onPressed: _logout,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 68,
      color: Colors.white.withValues(alpha: 0.06),
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  const _ProfileMenuItem({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.labelMedium(
                      color: AppColors.textPrimary,
                    ).copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall(),
                  ),
                ],
              ),
            ),
            if (showChevron && onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}
