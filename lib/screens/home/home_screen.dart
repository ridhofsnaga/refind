import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/bottom_sheet_panel.dart';
import '../../core/widgets/category_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/input_field.dart';
import '../../core/widgets/item_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/skeleton_loader.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/report_provider.dart';

/// Layar Beranda (Dashboard) dengan sapaan, pencarian, filter, dan bento grid 2 kolom.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReportProvider>().initDashboard();
      context.read<ProfileProvider>().loadNotifications();
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 220) {
      context.read<ReportProvider>().loadReports();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet() async {
    final provider = context.read<ReportProvider>();
    String selectedStatus = provider.selectedStatus;
    bool newestFirst = provider.newestFirst;
    final locationController =
        TextEditingController(text: provider.locationFilter);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: BottomSheetPanel(
                  title: 'Filter Laporan',
                  subtitle: 'PENYARINGAN LANJUTAN',
                  onClosePressed: () => Navigator.pop(ctx),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Status Laporan',
                        style: AppTextStyles.labelMedium(color: Colors.white),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final opt in [
                            (val: 'active', label: 'Aktif'),
                            (val: 'claimed', label: 'Diklaim'),
                            (val: 'resolved', label: 'Selesai'),
                            (val: 'all', label: 'Semua Status'),
                          ])
                            ChoiceChip(
                              label: Text(opt.label),
                              selected: selectedStatus == opt.val,
                              selectedColor: AppColors.lime,
                              backgroundColor: AppColors.surface,
                              labelStyle: AppTextStyles.labelMedium(
                                color: selectedStatus == opt.val
                                    ? AppColors.inkOnLime
                                    : AppColors.textPrimary,
                              ),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              onSelected: (_) {
                                setSheetState(() => selectedStatus = opt.val);
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      AppInputField(
                        label: 'Lokasi Kejadian',
                        controller: locationController,
                        hintText: 'Contoh: Kantin, Perpustakaan, FMIPA',
                        prefixIcon: Icons.location_on_outlined,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Urutkan',
                        style: AppTextStyles.labelMedium(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('Terbaru')),
                              selected: newestFirst,
                              selectedColor: AppColors.lime,
                              backgroundColor: AppColors.surface,
                              labelStyle: AppTextStyles.labelMedium(
                                color: newestFirst
                                    ? AppColors.inkOnLime
                                    : AppColors.textPrimary,
                              ),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              onSelected: (_) =>
                                  setSheetState(() => newestFirst = true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('Terlama')),
                              selected: !newestFirst,
                              selectedColor: AppColors.lime,
                              backgroundColor: AppColors.surface,
                              labelStyle: AppTextStyles.labelMedium(
                                color: !newestFirst
                                    ? AppColors.inkOnLime
                                    : AppColors.textPrimary,
                              ),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              onSelected: (_) =>
                                  setSheetState(() => newestFirst = false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        label: 'Terapkan Filter',
                        onPressed: () {
                          provider.setAdvancedFilters(
                            status: selectedStatus,
                            location: locationController.text,
                            newestFirst: newestFirst,
                          );
                          Navigator.pop(ctx);
                        },
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            _searchController.clear();
                            provider.resetFilters();
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            'Reset Semua Filter',
                            style:
                                AppTextStyles.labelMedium(color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      locationController.dispose();
    });
  }

  Future<void> _openNotificationsSheet() async {
    final profileProvider = context.read<ProfileProvider>();
    await profileProvider.loadNotifications(markRead: true);
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final items = ctx.watch<ProfileProvider>().notifications;
        return BottomSheetPanel(
          title: 'Notifikasi (${items.length})',
          subtitle: 'AKTIVITAS TERKINI',
          useVioletBackground: false,
          onClosePressed: () => Navigator.pop(ctx),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.55,
            ),
            child: items.isEmpty
                ? const EmptyState(
                    title: 'Belum Ada Notifikasi',
                    message:
                        'Pemberitahuan klaim baru atau keputusan pelapor akan tampil di sini.',
                    icon: Icons.notifications_none_rounded,
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final notif = items[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    notif.title,
                                    style: AppTextStyles.labelMedium(
                                      color: AppColors.lime,
                                    ),
                                  ),
                                ),
                                Text(
                                  DateFormatter.formatRelative(notif.createdAt),
                                  style: AppTextStyles.labelSmall(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              notif.message,
                              style: AppTextStyles.bodyMedium(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final reportProv = context.watch<ReportProvider>();
    final profileProv = context.watch<ProfileProvider>();
    final firstName = auth.profile?.firstName ?? 'Teman';
    final avatarUrl = auth.profile?.avatarUrl;

    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.lime,
          backgroundColor: AppColors.surface,
          onRefresh: () => reportProv.initDashboard(),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.screenPadding,
                  12,
                  AppConstants.screenPadding,
                  100,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Top bar greeting
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.go(AppRoutes.profile),
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.surfaceElevated,
                                backgroundImage: (avatarUrl != null &&
                                        avatarUrl.isNotEmpty)
                                    ? CachedNetworkImageProvider(avatarUrl)
                                    : null,
                                child:
                                    (avatarUrl == null || avatarUrl.isEmpty)
                                        ? Text(
                                            firstName[0].toUpperCase(),
                                            style: AppTextStyles.headlineMedium(
                                              color: AppColors.lime,
                                            ),
                                          )
                                        : null,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: AppColors.lime,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.midnight,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo,',
                                style: AppTextStyles.labelSmall(),
                              ),
                              Text(
                                '$firstName!',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.headlineMedium(),
                              ),
                            ],
                          ),
                        ),
                        // Tombol Search
                        _HeaderCircleButton(
                          icon: _showSearch
                              ? Icons.close_rounded
                              : Icons.search_rounded,
                          tooltip: 'Cari barang',
                          isActive: _showSearch,
                          onTap: () {
                            setState(() {
                              _showSearch = !_showSearch;
                              if (!_showSearch &&
                                  _searchController.text.isNotEmpty) {
                                _searchController.clear();
                                reportProv.onSearchChanged('');
                              }
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        // Tombol Notifikasi
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _HeaderCircleButton(
                              icon: Icons.notifications_none_rounded,
                              tooltip: 'Notifikasi',
                              onTap: _openNotificationsSheet,
                            ),
                            if (profileProv.unreadNotificationsCount > 0)
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: AppColors.lime,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Judul besar + badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            'Cari barangmu',
                            style: AppTextStyles.displayLarge()
                                .copyWith(fontSize: 32),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.violet,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'KAMPUS',
                            style: AppTextStyles.labelSmall(color: Colors.white)
                                .copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Subtitle jumlah laporan baru hari ini
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppColors.cyan,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: AppTextStyles.bodyMedium(),
                              children: [
                                const TextSpan(text: 'Ada '),
                                TextSpan(
                                  text:
                                      '${reportProv.todayCount} laporan baru',
                                  style: AppTextStyles.labelMedium(
                                    color: AppColors.textPrimary,
                                  ).copyWith(fontSize: 14),
                                ),
                                const TextSpan(text: ' hari ini'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Search bar pill (muncul saat ikon search ditekan atau sudah ada query)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: (_showSearch || reportProv.searchQuery.isNotEmpty)
                          ? Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: TextField(
                                controller: _searchController,
                                onChanged: reportProv.onSearchChanged,
                                style: AppTextStyles.bodyLarge(),
                                cursorColor: AppColors.lime,
                                decoration: InputDecoration(
                                  hintText: 'Cari nama barang (cth: Dompet, KTM)...',
                                  hintStyle: AppTextStyles.bodyMedium(),
                                  filled: true,
                                  fillColor: AppColors.surfaceElevated,
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    color: AppColors.lime,
                                  ),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            reportProv.onSearchChanged('');
                                          },
                                          icon: const Icon(
                                            Icons.clear_rounded,
                                            color: AppColors.textSecondary,
                                          ),
                                        )
                                      : null,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(999),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 16),

                    // Bar kontrol: Filter icon, Segmented All/Lost/Found, + Lapor
                    Row(
                      children: [
                        _HeaderCircleButton(
                          icon: Icons.tune_rounded,
                          tooltip: 'Filter lanjutan',
                          isActive: reportProv.hasActiveFilters,
                          onTap: _openFilterSheet,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SegmentedControl<String?>(
                            selectedValue: reportProv.selectedType,
                            items: const [
                              (value: null, label: 'Semua', icon: null),
                              (value: 'lost', label: 'Hilang', icon: null),
                              (value: 'found', label: 'Temuan', icon: null),
                            ],
                            onChanged: reportProv.setTypeFilter,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: AppColors.lime,
                          shape: const StadiumBorder(),
                          child: InkWell(
                            onTap: () => context.push(AppRoutes.createReport),
                            customBorder: const StadiumBorder(),
                            child: Container(
                              height: 46,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.add_rounded,
                                    size: 18,
                                    color: AppColors.inkOnLime,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Lapor',
                                    style: AppTextStyles.labelMedium(
                                      color: AppColors.inkOnLime,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Chip kategori horizontal
                    SizedBox(
                      height: 42,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: CategoryChip(
                              label: 'Semua',
                              isSelected: reportProv.selectedCategoryId == null,
                              onTap: () => reportProv.setCategoryFilter(null),
                            ),
                          ),
                          ...reportProv.categories.map((cat) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: CategoryChip(
                                label: cat.displayName,
                                icon: AppConstants.categoryIcon(cat.name),
                                isSelected:
                                    reportProv.selectedCategoryId == cat.id,
                                onTap: () => reportProv.setCategoryFilter(cat.id),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Isi daftar laporan: Loading / Error / Empty / Bento Grid 2 kolom
                    if (reportProv.isLoading)
                      const SkeletonGridLoader(itemCount: 4)
                    else if (reportProv.errorMessage != null &&
                        reportProv.reports.isEmpty)
                      ErrorState(
                        message: reportProv.errorMessage!,
                        onRetry: () => reportProv.loadReports(reset: true),
                      )
                    else if (reportProv.reports.isEmpty)
                      EmptyState(
                        title: 'Laporan Tidak Ditemukan',
                        message: reportProv.hasActiveFilters
                            ? 'Tidak ada laporan yang cocok dengan filter atau kata kunci Anda.'
                            : 'Belum ada laporan barang aktif saat ini.',
                        icon: Icons.inventory_2_outlined,
                        actionLabel: reportProv.hasActiveFilters
                            ? 'Reset Filter'
                            : 'Buat Laporan Baru',
                        onAction: reportProv.hasActiveFilters
                            ? () {
                                _searchController.clear();
                                reportProv.resetFilters();
                              }
                            : () => context.push(AppRoutes.createReport),
                      )
                    else ...[
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: reportProv.reports.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 310,
                        ),
                        itemBuilder: (context, index) {
                          final item = reportProv.reports[index];
                          return ItemCard(
                            title: item.title,
                            type: item.type,
                            status: item.status,
                            categoryName: item.category?.name ?? 'Others',
                            location: item.location,
                            incidentDate: item.incidentDate,
                            imageUrl: item.imageUrl,
                            isHighlighted: index == 0,
                            claimCount: item.claimCount,
                            onTap: () => context.push(
                              AppRoutes.itemDetailPath(item.id),
                            ),
                          );
                        },
                      ),
                      if (reportProv.isLoadingMore)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.lime,
                            ),
                          ),
                        ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: isActive ? AppColors.violet : AppColors.surface,
          shape: CircleBorder(
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                color: isActive ? Colors.white : AppColors.textPrimary,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
