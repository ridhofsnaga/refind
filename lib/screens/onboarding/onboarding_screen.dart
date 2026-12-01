import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../providers/auth_provider.dart';

/// Layar pengantar satu kali bagi pengguna baru dengan latar ungu dan kartu miring glass.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _slides = [
    (
      prefix: 'Setiap barang ',
      highlight: 'pantas',
      suffix: ' ditemukan.',
      description:
          'Ekosistem pelacak barang hilang di kampus. Laporkan kehilangan atau temuan dalam hitungan detik.',
      cardTitle: 'Dompet Hitam',
      cardLocation: 'Hilang di Kantin Pusat',
      cardBadge: 'RADAR',
      progress: 0.24,
      statusText: 'Aktif',
    ),
    (
      prefix: 'Verifikasi ',
      highlight: 'aman',
      suffix: ' tanpa ragu.',
      description:
          'Pengklaim menyertakan bukti ciri khusus. Kontak pelapor hanya terbuka setelah klaim disetujui.',
      cardTitle: 'Kunci Motor Honda',
      cardLocation: 'Ditemukan di Parkiran FMIPA',
      cardBadge: 'TERVERIFIKASI',
      progress: 0.72,
      statusText: 'Diklaim',
    ),
    (
      prefix: 'Kembali ke ',
      highlight: 'pemilik',
      suffix: ' aslinya.',
      description:
          'Pantau progres klaim dari beranda hingga serah terima langsung di lingkungan kampus.',
      cardTitle: 'KTM Mahasiswa',
      cardLocation: 'Diserahkan di Perpus Lt. 2',
      cardBadge: 'SELESAI',
      progress: 1.0,
      statusText: 'Selesai',
    ),
  ];

  Future<void> _finishOnboarding() async {
    await context.read<AuthProvider>().completeOnboarding();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_currentPage];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.5, 1.0],
            colors: [
              AppColors.violet,
              AppColors.violetDeep,
              AppColors.midnight,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: logo dan tombol Lewati
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ReFind',
                          style: AppTextStyles.headlineMedium(
                            color: Colors.white,
                          ).copyWith(fontSize: 24, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.lime,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    Material(
                      color: AppColors.midnight.withValues(alpha: 0.45),
                      shape: const StadiumBorder(),
                      child: InkWell(
                        onTap: _finishOnboarding,
                        customBorder: const StadiumBorder(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lewati',
                                style: AppTextStyles.labelMedium(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Carousel kartu glass miring
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final s = _slides[index];
                      return Center(
                        child: _TiltedShowcaseCard(
                          title: s.cardTitle,
                          location: s.cardLocation,
                          badge: s.cardBadge,
                          progress: s.progress,
                          statusText: s.statusText,
                          onPrevious: _currentPage > 0
                              ? () => _pageController.previousPage(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                  )
                              : null,
                        ),
                      );
                    },
                  ),
                ),

                // Judul besar dengan kata sorotan berbingkai pill
                RichText(
                  text: TextSpan(
                    style: AppTextStyles.displayLarge(color: Colors.white)
                        .copyWith(fontSize: 34, height: 1.15),
                    children: [
                      TextSpan(text: slide.prefix),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            slide.highlight,
                            style: AppTextStyles.displayLarge(
                              color: AppColors.lime,
                            ).copyWith(fontSize: 30, height: 1.05),
                          ),
                        ),
                      ),
                      TextSpan(text: slide.suffix),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  slide.description,
                  style: AppTextStyles.bodyLarge(
                    color: AppColors.textPrimary.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 24),

                // Indikator halaman
                Row(
                  children: List.generate(_slides.length, (i) {
                    final active = i == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: active ? 28 : 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.lime
                            : Colors.white.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),

                PrimaryButton(
                  label: _currentPage < _slides.length - 1
                      ? 'Lanjutkan'
                      : 'Mulai Sekarang',
                  icon: Icons.north_east_rounded,
                  onPressed: () {
                    if (_currentPage < _slides.length - 1) {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      );
                    } else {
                      _finishOnboarding();
                    }
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TiltedShowcaseCard extends StatelessWidget {
  const _TiltedShowcaseCard({
    required this.title,
    required this.location,
    required this.badge,
    required this.progress,
    required this.statusText,
    this.onPrevious,
  });

  final String title;
  final String location;
  final String badge;
  final double progress;
  final String statusText;
  final VoidCallback? onPrevious;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Kartu lime miring di belakang
          Transform.rotate(
            angle: 0.11,
            child: Container(
              width: 285,
              height: 178,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.lime,
                borderRadius: BorderRadius.circular(28),
              ),
              alignment: Alignment.topRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.inkOnLime,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: AppTextStyles.labelSmall(color: AppColors.lime)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          // Kartu kaca translucent miring di depan
          Transform.rotate(
            angle: -0.05,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  width: 295,
                  height: 185,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.midnight.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.lime.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.bolt_rounded,
                              color: AppColors.lime,
                            ),
                          ),
                          StatusChip(
                            label: statusText,
                            color: AppColors.lime,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.14),
                            textColor: Colors.white,
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        title,
                        style: AppTextStyles.headlineMedium(color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelSmall(
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.14),
                                color: AppColors.lime,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${(progress * 100).round()}%',
                            style: AppTextStyles.labelSmall(
                              color: AppColors.lime,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Tombol lingkaran cyan aksen
          Positioned(
            bottom: 8,
            left: math.max(8, MediaQuery.of(context).size.width * 0.04),
            child: GestureDetector(
              onTap: onPrevious,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.cyan,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cyan.withValues(alpha: 0.35),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.inkOnLime,
                  size: 26,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
