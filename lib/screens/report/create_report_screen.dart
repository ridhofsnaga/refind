import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/image_helper.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/category_chip.dart';
import '../../core/widgets/input_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/category_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../repositories/error_mapper.dart';

/// Alur pembuatan laporan 2 langkah: pilih tipe (Lost/Found) lalu isi detail & foto barang.
class CreateReportScreen extends StatefulWidget {
  const CreateReportScreen({super.key});

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _contactController = TextEditingController();
  late final TextEditingController _dateController;

  int _step = 1;
  String _type = 'lost';
  int? _selectedCategoryId;
  DateTime _incidentDate = DateTime.now();
  File? _selectedImage;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController(
      text: DateFormatter.formatShort(_incidentDate),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final defaultContact = (auth.profile?.phone?.isNotEmpty ?? false)
          ? auth.profile!.phone!
          : (auth.currentUser?.email ?? '');
      if (_contactController.text.isEmpty) {
        _contactController.text = defaultContact;
      }
      final reportProv = context.read<ReportProvider>();
      if (reportProv.categories.isEmpty) {
        reportProv.loadCategories().then((_) {
          if (!mounted) return;
          if (_selectedCategoryId == null && reportProv.categories.isNotEmpty) {
            setState(() {
              _selectedCategoryId = reportProv.categories.first.id;
            });
          }
        });
      } else if (_selectedCategoryId == null) {
        setState(() {
          _selectedCategoryId = reportProv.categories.first.id;
        });
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _contactController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final result = await ImageHelper.pickAndCompress(source);
      if (result != null && mounted) {
        setState(() {
          _selectedImage = result.file;
          _submitError = null;
        });
      }
    } on ImageValidationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memproses foto yang dipilih.')),
      );
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _incidentDate,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      helpText: 'Pilih Tanggal Kejadian',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null && mounted) {
      setState(() {
        _incidentDate = picked;
        _dateController.text = DateFormatter.formatShort(picked);
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final categories = context.read<ReportProvider>().categories;
    final categoryId = _selectedCategoryId ??
        (categories.isNotEmpty ? categories.first.id : null);
    if (categoryId == null) {
      setState(() {
        _submitError = 'Kategori belum tersedia. Muat ulang dan coba lagi.';
      });
      return;
    }

    // PRD 5.3: Foto wajib untuk laporan Found
    if (_type == 'found' && _selectedImage == null) {
      setState(() {
        _submitError = 'Foto barang wajib dilampirkan untuk laporan temuan.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      await context.read<ReportProvider>().createReport(
            type: _type,
            title: _titleController.text,
            categoryId: categoryId,
            description: _descriptionController.text,
            location: _locationController.text,
            incidentDate: _incidentDate,
            contactInfo: _contactController.text,
            imageFile: _selectedImage,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan berhasil dikirim!')),
      );
      context.pop(true);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitError = e.message;
        _isSubmitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = 'Gagal mengirim laporan. Periksa koneksi Anda.';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<ReportProvider>().categories;
    final activeCategoryId = _selectedCategoryId ??
        (categories.isNotEmpty ? categories.first.id : null);

    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        child: _step == 1
            ? _buildStepOne()
            : _buildStepTwo(categories, activeCategoryId),
      ),
    );
  }

  Widget _buildStepOne() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => context.pop(),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.textPrimary,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.lime,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'LANGKAH 1 / 2',
                      style: AppTextStyles.labelSmall(
                        color: AppColors.textPrimary,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text('Apa yang', style: AppTextStyles.displayLarge()),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'terjadi?',
                  style: AppTextStyles.displayLarge(color: AppColors.inkOnLime)
                      .copyWith(fontSize: 32),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Pilih jenis laporan barangmu untuk memulai proses pencarian di kampus.',
            style: AppTextStyles.bodyLarge(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),

          // Kartu Lost Item (Ungu)
          _TypeSelectionCard(
            badge: 'BARANG HILANG',
            badgeBg: AppColors.cyan,
            badgeFg: AppColors.inkOnLime,
            title: 'Saya kehilangan barang',
            description:
                'Buat laporan detail agar teman kampus atau petugas dapat membantu menemukan.',
            footerChip: 'Cantumkan ciri & lokasi terakhir',
            icon: Icons.travel_explore_rounded,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.violet, AppColors.violetDeep],
            ),
            textColor: Colors.white,
            onTap: () => setState(() {
              _type = 'lost';
              _step = 2;
              _submitError = null;
            }),
          ),
          const SizedBox(height: 16),

          // Kartu Found Item (Lime)
          _TypeSelectionCard(
            badge: 'BARANG TEMUAN',
            badgeBg: AppColors.inkOnLime,
            badgeFg: AppColors.lime,
            title: 'Saya menemukan barang',
            description:
                'Bantu pemilik aslinya menemukan barang berharga mereka kembali dengan aman.',
            footerChip: 'Wajib unggah foto fisik barang',
            icon: Icons.volunteer_activism_rounded,
            backgroundColor: AppColors.lime,
            textColor: AppColors.inkOnLime,
            onTap: () => setState(() {
              _type = 'found';
              _step = 2;
              _submitError = null;
            }),
          ),
          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Titip di Pos Keamanan Kampus?',
                        style: AppTextStyles.labelMedium().copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Cantumkan lokasi penitipan bila barang Anda serahkan ke pos satpam.',
                        style: AppTextStyles.labelSmall(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepTwo(
    List<CategoryModel> categories,
    int? activeCategoryId,
  ) {
    final isFound = _type == 'found';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.screenPadding),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header langkah 2
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _step = 1),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.textPrimary,
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Detail Laporan',
                    style: AppTextStyles.headlineMedium(),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isFound ? AppColors.lime : AppColors.violet,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isFound ? 'TEMUAN' : 'HILANG',
                    style: AppTextStyles.labelSmall(
                      color: isFound ? AppColors.inkOnLime : Colors.white,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => context.pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.textPrimary,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Petunjuk khusus laporan Found (PRD 6.3)
            if (isFound) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.cyan.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, color: AppColors.cyan),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Jangan sebutkan ciri khusus agar pemilik asli dapat membuktikannya.',
                        style: AppTextStyles.bodyMedium(color: AppColors.cyan),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Kartu Upload Foto
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.violet.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_a_photo_outlined,
                          color: Color(0xFFB79CFF),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isFound
                                  ? 'Foto Barang (Wajib) *'
                                  : 'Foto Barang (Disarankan)',
                              style: AppTextStyles.cardTitle(),
                            ),
                            Text(
                              'Format JPG, PNG, WebP maksimal 5 MB',
                              style: AppTextStyles.labelSmall(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_selectedImage != null) ...[
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.file(
                            _selectedImage!,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: IconButton(
                            onPressed: () =>
                                setState(() => _selectedImage = null),
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  AppColors.midnight.withValues(alpha: 0.8),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: _PickerActionButton(
                          icon: Icons.camera_alt_outlined,
                          label: 'Kamera',
                          onTap: () => _pickImage(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PickerActionButton(
                          icon: Icons.photo_library_outlined,
                          label: 'Galeri',
                          onTap: () => _pickImage(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Nama Barang
            _SectionCard(
              child: AppInputField(
                label: 'Nama Barang *',
                controller: _titleController,
                hintText: 'Contoh: Kunci Motor Honda Vario',
                trailingLabel: '3–80 karakter',
                validator: AppValidators.itemTitle,
              ),
            ),
            const SizedBox(height: 14),

            // Kategori
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kategori *',
                    style: AppTextStyles.labelMedium().copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  if (categories.isEmpty)
                    Row(
                      children: [
                        const Text('Kategori belum termuat'),
                        TextButton(
                          onPressed: () =>
                              context.read<ReportProvider>().loadCategories(),
                          child: const Text('Muat Ulang'),
                        ),
                      ],
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        return CategoryChip(
                          label: cat.displayName,
                          icon: AppConstants.categoryIcon(cat.name),
                          isSelected: activeCategoryId == cat.id,
                          useLimeWhenSelected: true,
                          onTap: () =>
                              setState(() => _selectedCategoryId = cat.id),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Deskripsi
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppInputField(
                    label: 'Deskripsi Barang *',
                    controller: _descriptionController,
                    hintText: isFound
                        ? 'Jelaskan jenis barang dan kondisi umum tanpa membocorkan ciri rahasia...'
                        : 'Jelaskan ciri fisik, warna, atau detail yang mudah dikenali...',
                    maxLines: 4,
                    maxLength: 500,
                    validator: AppValidators.itemDescription,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Jangan mencantumkan data rahasia seperti isi lengkap dompet atau nomor PIN.',
                          style: AppTextStyles.labelSmall(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Lokasi & Tanggal Kejadian
            _SectionCard(
              child: Column(
                children: [
                  AppInputField(
                    label: 'Lokasi Kejadian *',
                    controller: _locationController,
                    hintText: 'Contoh: Gedung FMIPA lantai 2',
                    prefixIcon: Icons.location_on_outlined,
                    validator: AppValidators.location,
                  ),
                  const SizedBox(height: 16),
                  AppInputField(
                    label: 'Tanggal Kejadian *',
                    readOnly: true,
                    onTap: _pickDate,
                    prefixIcon: Icons.calendar_today_outlined,
                    hintText: DateFormatter.formatShort(_incidentDate),
                    controller: _dateController,
                    suffixIcon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Kontak & Privasi
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppInputField(
                    label: 'Kontak Pelapor *',
                    controller: _contactController,
                    hintText: 'Nomor WhatsApp atau email aktif',
                    prefixIcon: Icons.phone_outlined,
                    trailingLabel: 'TERKUNCI',
                    trailingLabelColor: AppColors.cyan,
                    validator: AppValidators.contactInfo,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.violet.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kontak Anda tidak ditampilkan publik dan hanya terbuka setelah klaim disetujui.',
                            style: AppTextStyles.labelSmall(
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Error banner + tombol Retry (PRD 6.5)
            if (_submitError != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _submitError!,
                      style: AppTextStyles.bodyMedium(color: AppColors.danger),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _isSubmitting ? null : _submit,
                      icon: const Icon(Icons.refresh_rounded,
                          color: AppColors.lime),
                      label: Text(
                        'Coba Lagi',
                        style: AppTextStyles.labelMedium(color: AppColors.lime),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 22),
            PrimaryButton(
              label: 'Kirim Laporan',
              icon: Icons.arrow_upward_rounded,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _TypeSelectionCard extends StatelessWidget {
  const _TypeSelectionCard({
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.description,
    required this.footerChip,
    required this.icon,
    required this.textColor,
    required this.onTap,
    this.gradient,
    this.backgroundColor,
  });

  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String description;
  final String footerChip;
  final IconData icon;
  final Color textColor;
  final VoidCallback onTap;
  final Gradient? gradient;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: backgroundColor,
          gradient: gradient,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: AppTextStyles.labelSmall(color: badgeFg).copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: textColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: textColor, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: AppTextStyles.displayLarge(color: textColor)
                  .copyWith(fontSize: 26),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: AppTextStyles.bodyMedium(
                color: textColor.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: textColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      footerChip,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall(color: textColor),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: AppColors.midnight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.north_east_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: child,
    );
  }
}

class _PickerActionButton extends StatelessWidget {
  const _PickerActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: AppColors.lime),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTextStyles.labelMedium(color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
