import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/input_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../providers/auth_provider.dart';

/// Layar pendaftaran akun baru dengan validasi lengkap & indikator kekuatan kata sandi.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = true;
  int _passwordStrength = 0; // 0..3

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _evaluatePassword(String value) {
    int score = 0;
    if (value.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[0-9]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(value) && value.length >= 10) {
      score++;
    }
    setState(() => _passwordStrength = score);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setujui Syarat & Ketentuan terlebih dahulu.'),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final result = await auth.signUp(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      phone: _phoneController.text,
    );

    if (!mounted) return;
    if (!result.success) return;

    if (result.needsEmailConfirmation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pendaftaran berhasil! Cek email untuk verifikasi sebelum masuk.',
          ),
        ),
      );
      context.go(AppRoutes.login);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selamat datang di ReFind!')),
      );
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final passwordsMatch = _confirmController.text.isNotEmpty &&
        _confirmController.text == _passwordController.text;

    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.screenPadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.textPrimary,
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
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
                            'Langkah 1 dari 1',
                            style: AppTextStyles.labelSmall(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Judul besar
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text('Buat', style: AppTextStyles.displayLarge()),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'akun',
                        style: AppTextStyles.headlineMedium(
                          color: AppColors.lime,
                        ),
                      ),
                    ),
                    Text('baru.', style: AppTextStyles.displayLarge()),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Daftar untuk mulai melaporkan barang hilang atau membantu mengembalikan barang temuan di kampus.',
                  style: AppTextStyles.bodyMedium(),
                ),
                const SizedBox(height: 24),

                AppInputField(
                  label: 'Nama Lengkap *',
                  controller: _nameController,
                  hintText: 'Contoh: Muhammad Ridho',
                  prefixIcon: Icons.person_outline_rounded,
                  textInputAction: TextInputAction.next,
                  validator: AppValidators.fullName,
                ),
                const SizedBox(height: 16),

                AppInputField(
                  label: 'Email *',
                  controller: _emailController,
                  hintText: 'nama@mahasiswa.ac.id',
                  prefixIcon: Icons.school_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  trailingLabel: 'WAJIB VALID',
                  validator: AppValidators.email,
                ),
                const SizedBox(height: 16),

                AppInputField(
                  label: 'Nomor Telepon / WhatsApp (opsional)',
                  controller: _phoneController,
                  hintText: '081234567890',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: AppValidators.optionalPhone,
                ),
                const SizedBox(height: 16),

                AppInputField(
                  label: 'Kata Sandi *',
                  controller: _passwordController,
                  hintText: 'Minimal 8 karakter',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  validator: AppValidators.password,
                  onChanged: _evaluatePassword,
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Indikator kekuatan sandi
                Row(
                  children: [
                    _StrengthSegment(
                      active: _passwordStrength >= 1,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 6),
                    _StrengthSegment(
                      active: _passwordStrength >= 2,
                      color: AppColors.violet,
                    ),
                    const SizedBox(width: 6),
                    _StrengthSegment(
                      active: _passwordStrength >= 3,
                      color: AppColors.lime,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _passwordStrength == 0
                          ? 'Belum diisi'
                          : _passwordStrength == 1
                              ? 'Cukup'
                              : _passwordStrength == 2
                                  ? 'Kuat'
                                  : 'Sangat Kuat',
                      style: AppTextStyles.labelSmall(
                        color: _passwordStrength >= 3
                            ? AppColors.lime
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                AppInputField(
                  label: 'Konfirmasi Kata Sandi *',
                  controller: _confirmController,
                  hintText: 'Ulangi kata sandi',
                  prefixIcon: Icons.verified_user_outlined,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  validator: (val) => AppValidators.confirmPassword(
                    val,
                    _passwordController.text,
                  ),
                  onChanged: (_) => setState(() {}),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (passwordsMatch)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.lime,
                            size: 20,
                          ),
                        ),
                      IconButton(
                        onPressed: () {
                          setState(() => _obscureConfirm = !_obscureConfirm);
                        },
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Persetujuan syarat komunitas
                GestureDetector(
                  onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _acceptedTerms
                                ? AppColors.lime
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _acceptedTerms
                                  ? AppColors.lime
                                  : AppColors.textSecondary,
                              width: 1.5,
                            ),
                          ),
                          child: _acceptedTerms
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: AppColors.inkOnLime,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Saya setuju dengan kode etik komunitas ReFind Kampus untuk menjaga kejujuran klaim.',
                            style: AppTextStyles.bodyMedium(
                              color: AppColors.textPrimary,
                            ).copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Info privasi kontak
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.violet,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Privasi Kontak Terlindungi',
                              style: AppTextStyles.labelMedium(),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Nomor kontak hanya dibuka bagi pengklaim yang disetujui.',
                              style: AppTextStyles.labelSmall(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                if (auth.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      auth.errorMessage!,
                      style: AppTextStyles.bodyMedium(color: AppColors.danger),
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Daftar Akun',
                  icon: Icons.north_east_rounded,
                  isLoading: auth.isLoading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 18),

                Center(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Sudah punya akun? ',
                        style: AppTextStyles.bodyMedium(),
                      ),
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Text(
                          'Masuk',
                          style: AppTextStyles.labelMedium(
                            color: AppColors.lime,
                          ).copyWith(fontSize: 14),
                        ),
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
}

class _StrengthSegment extends StatelessWidget {
  const _StrengthSegment({required this.active, required this.color});

  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 5,
        decoration: BoxDecoration(
          color: active ? color : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}
