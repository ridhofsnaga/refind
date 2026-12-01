import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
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
import '../../core/widgets/segmented_control.dart';
import '../../models/report_model.dart';
import '../../providers/report_provider.dart';
import '../../repositories/error_mapper.dart';

/// Layar ubah laporan milik sendiri (hanya tersedia sebelum berstatus Resolved).
class EditReportScreen extends StatefulWidget {
  const EditReportScreen({super.key, required this.report});

  final ReportModel report;

  @override
  State<EditReportScreen> createState() => _EditReportScreenState();
}

class _EditReportScreenState extends State<EditReportScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _contactController;
  late final TextEditingController _dateController;

  late String _type;
  late int _categoryId;
  late DateTime _incidentDate;
  File? _newImage;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.report.title);
    _descriptionController =
        TextEditingController(text: widget.report.description);
    _locationController = TextEditingController(text: widget.report.location);
    _contactController =
        TextEditingController(text: widget.report.contactInfo ?? '');
    _type = widget.report.type;
    _categoryId = widget.report.categoryId;
    _incidentDate = widget.report.incidentDate;
    _dateController = TextEditingController(
      text: DateFormatter.formatShort(_incidentDate),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reportProv = context.read<ReportProvider>();
      if (reportProv.categories.isEmpty) {
        reportProv.loadCategories();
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
          _newImage = result.file;
          _errorMessage = null;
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
      initialDate: _incidentDate.isAfter(now) ? now : _incidentDate,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _incidentDate = picked;
        _dateController.text = DateFormatter.formatShort(picked);
      });
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final hasExistingPhoto =
        (widget.report.imagePath?.isNotEmpty ?? false) || _newImage != null;
    if (_type == 'found' && !hasExistingPhoto) {
      setState(() {
        _errorMessage = 'Foto barang wajib dilampirkan untuk laporan temuan.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await context.read<ReportProvider>().updateReport(
            reportId: widget.report.id,
            type: _type,
            title: _titleController.text,
            categoryId: _categoryId,
            description: _descriptionController.text,
            location: _locationController.text,
            incidentDate: _incidentDate,
            contactInfo: _contactController.text,
            existingImagePath: widget.report.imagePath,
            newImageFile: _newImage,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan laporan berhasil disimpan.')),
      );
      context.pop(true);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal menyimpan perubahan laporan.';
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<ReportProvider>().categories;

    return Scaffold(
      backgroundColor: AppColors.midnight,
      appBar: AppBar(
        title: Text('Ubah Laporan', style: AppTextStyles.headlineMedium()),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.screenPadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedControl<String>(
                  selectedValue: _type,
                  items: const [
                    (value: 'lost', label: 'Barang Hilang', icon: null),
                    (value: 'found', label: 'Barang Temuan', icon: null),
                  ],
                  onChanged: (val) => setState(() => _type = val),
                ),
                const SizedBox(height: 16),

                // Preview foto
                if (_newImage != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(
                      _newImage!,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else if (widget.report.imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CachedNetworkImage(
                      imageUrl: widget.report.imageUrl!,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Ganti Kamera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Ganti Galeri'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                AppInputField(
                  label: 'Nama Barang *',
                  controller: _titleController,
                  validator: AppValidators.itemTitle,
                ),
                const SizedBox(height: 14),

                Text(
                  'Kategori *',
                  style: AppTextStyles.labelMedium().copyWith(fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    return CategoryChip(
                      label: cat.displayName,
                      icon: AppConstants.categoryIcon(cat.name),
                      isSelected: _categoryId == cat.id,
                      useLimeWhenSelected: true,
                      onTap: () => setState(() => _categoryId = cat.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                AppInputField(
                  label: 'Deskripsi Barang *',
                  controller: _descriptionController,
                  maxLines: 4,
                  maxLength: 500,
                  validator: AppValidators.itemDescription,
                ),
                const SizedBox(height: 14),

                AppInputField(
                  label: 'Lokasi Kejadian *',
                  controller: _locationController,
                  prefixIcon: Icons.location_on_outlined,
                  validator: AppValidators.location,
                ),
                const SizedBox(height: 14),

                AppInputField(
                  label: 'Tanggal Kejadian *',
                  readOnly: true,
                  onTap: _pickDate,
                  prefixIcon: Icons.calendar_today_outlined,
                  controller: _dateController,
                ),
                const SizedBox(height: 14),

                AppInputField(
                  label: 'Kontak Pelapor *',
                  controller: _contactController,
                  prefixIcon: Icons.phone_outlined,
                  validator: AppValidators.contactInfo,
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage!,
                    style: AppTextStyles.bodyMedium(color: AppColors.danger),
                  ),
                ],

                const SizedBox(height: 22),
                PrimaryButton(
                  label: 'Simpan Perubahan',
                  icon: Icons.check_rounded,
                  isLoading: _isSaving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
