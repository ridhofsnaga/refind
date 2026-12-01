import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/image_helper.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/bottom_sheet_panel.dart';
import '../../core/widgets/input_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../models/report_model.dart';
import '../../providers/claim_provider.dart';

/// Bottom sheet pengajuan klaim kepemilikan barang dengan bukti teks dan foto opsional.
class ClaimBottomSheet extends StatefulWidget {
  const ClaimBottomSheet({super.key, required this.report});

  final ReportModel report;

  @override
  State<ClaimBottomSheet> createState() => _ClaimBottomSheetState();
}

class _ClaimBottomSheetState extends State<ClaimBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  File? _proofImage;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickProof(ImageSource source) async {
    try {
      final result = await ImageHelper.pickAndCompress(source);
      if (result != null && mounted) {
        setState(() => _proofImage = result.file);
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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final claimProv = context.read<ClaimProvider>();
    final ok = await claimProv.submitClaim(
      reportId: widget.report.id,
      message: _messageController.text,
      proofImageFile: _proofImage,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Klaim berhasil dikirim! Menunggu tinjauan pelapor.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final claimProv = context.watch<ClaimProvider>();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: BottomSheetPanel(
          title: 'Ajukan Klaim Barang',
          subtitle: 'LANGKAH VERIFIKASI',
          onClosePressed: () => Navigator.pop(context),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Ringkasan barang
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.midnight.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: widget.report.imageUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: widget.report.imageUrl!,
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
                              'PERLU DICOCOKKAN',
                              style: AppTextStyles.labelSmall(
                                color: AppColors.lime,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.report.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cardTitle(color: Colors.white),
                            ),
                            Text(
                              '${widget.report.location} • ${DateFormatter.formatCompact(widget.report.incidentDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelSmall(
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Petunjuk verifikasi
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.verified_user_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verifikasi Kepemilikan',
                              style: AppTextStyles.labelMedium(
                                color: Colors.white,
                              ).copyWith(fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Jelaskan ciri khusus, isi barang, atau perkiraan waktu hilang agar pelapor yakin barang ini milik Anda.',
                              style: AppTextStyles.labelSmall(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                AppInputField(
                  label: 'Bukti Kepemilikan & Ciri Spesifik *',
                  controller: _messageController,
                  hintText:
                      'Contoh: Di bagian dalam ada stiker kecil dan kartu atas nama...',
                  maxLines: 4,
                  maxLength: 500,
                  trailingLabel: 'Min. 20 karakter',
                  validator: AppValidators.claimMessage,
                ),
                const SizedBox(height: 12),

                // Foto bukti opsional
                Text(
                  'Tambah Foto Bukti (Opsional)',
                  style: AppTextStyles.labelMedium(color: Colors.white)
                      .copyWith(fontSize: 13),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.midnight.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Column(
                    children: [
                      if (_proofImage != null) ...[
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(
                                _proofImage!,
                                height: 140,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 6,
                              right: 6,
                              child: IconButton(
                                onPressed: () =>
                                    setState(() => _proofImage = null),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.midnight,
                                  foregroundColor: Colors.white,
                                ),
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ] else ...[
                        Text(
                          'Foto barang saat masih Anda miliki atau bukti struk pembelian (maks 5 MB).',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelSmall(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: SecondaryButton(
                              label: 'Kamera',
                              icon: Icons.camera_alt_outlined,
                              height: 42,
                              backgroundColor: AppColors.surface,
                              onPressed: () => _pickProof(ImageSource.camera),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SecondaryButton(
                              label: 'Galeri',
                              icon: Icons.photo_library_outlined,
                              height: 42,
                              backgroundColor: AppColors.surface,
                              onPressed: () => _pickProof(ImageSource.gallery),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (claimProv.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      claimProv.errorMessage!,
                      style: AppTextStyles.bodyMedium(color: Colors.white),
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                PrimaryButton(
                  label: 'Kirim Bukti Klaim',
                  icon: Icons.north_east_rounded,
                  isLoading: claimProv.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SecondaryButton(
                    label: 'Batal',
                    backgroundColor: AppColors.midnight.withValues(alpha: 0.45),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
