import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/image_helper.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/bottom_sheet_panel.dart';
import '../../core/widgets/input_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/profile_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';

/// Bottom sheet untuk mengubah nama lengkap, nomor telepon, dan foto profil.
class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key, required this.profile});

  final ProfileModel profile;

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  File? _avatarFile;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);
    _phoneController = TextEditingController(text: widget.profile.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final res = await ImageHelper.pickAndCompress(ImageSource.gallery);
      if (res != null && mounted) {
        setState(() => _avatarFile = res.file);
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

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final profileProv = context.read<ProfileProvider>();
    final updated = await profileProv.updateProfile(
      fullName: _nameController.text,
      phone: _phoneController.text,
      avatarFile: _avatarFile,
    );

    if (!mounted) return;
    if (updated != null) {
      context.read<AuthProvider>().setProfile(updated);
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ProfileProvider>();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: BottomSheetPanel(
          title: 'Edit Profil',
          subtitle: 'PENGATURAN AKUN',
          useVioletBackground: false,
          onClosePressed: () => Navigator.pop(context),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.surfaceElevated,
                        backgroundImage: _avatarFile != null
                            ? FileImage(_avatarFile!) as ImageProvider
                            : (widget.profile.avatarUrl != null &&
                                    widget.profile.avatarUrl!.isNotEmpty)
                                ? CachedNetworkImageProvider(
                                    widget.profile.avatarUrl!,
                                  )
                                : null,
                        child: (_avatarFile == null &&
                                (widget.profile.avatarUrl == null ||
                                    widget.profile.avatarUrl!.isEmpty))
                            ? Text(
                                widget.profile.firstName[0].toUpperCase(),
                                style: AppTextStyles.displayLarge(
                                  color: AppColors.lime,
                                ),
                              )
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: AppColors.lime,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 16,
                            color: AppColors.inkOnLime,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                AppInputField(
                  label: 'Nama Lengkap *',
                  controller: _nameController,
                  prefixIcon: Icons.person_outline_rounded,
                  validator: AppValidators.fullName,
                ),
                const SizedBox(height: 14),
                AppInputField(
                  label: 'Nomor Telepon / WhatsApp',
                  controller: _phoneController,
                  hintText: '081234567890',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: AppValidators.optionalPhone,
                ),
                if (prov.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    prov.errorMessage!,
                    style: AppTextStyles.bodyMedium(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Simpan Perubahan',
                  icon: Icons.check_rounded,
                  isLoading: prov.isSaving,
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
