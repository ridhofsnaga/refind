import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Panel bottom sheet berwarna ungu dengan radius atas 32 px sesuai PRD 7.5.
class BottomSheetPanel extends StatelessWidget {
  const BottomSheetPanel({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.onAddPressed,
    this.onClosePressed,
    this.useVioletBackground = true,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final VoidCallback? onAddPressed;
  final VoidCallback? onClosePressed;
  final bool useVioletBackground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: useVioletBackground ? AppColors.violet : AppColors.surface,
        gradient: useVioletBackground
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.violet, AppColors.violetDeep],
              )
            : null,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppConstants.sheetRadius),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subtitle != null) ...[
                      Text(
                        subtitle!,
                        style: AppTextStyles.labelSmall(
                          color: Colors.white.withValues(alpha: 0.78),
                        ).copyWith(letterSpacing: 0.7),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      title,
                      style: AppTextStyles.headlineMedium(color: Colors.white),
                    ),
                  ],
                ),
              ),
              if (onAddPressed != null)
                _CircleIconButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Tambah',
                  onTap: onAddPressed!,
                ),
              if (onClosePressed != null) ...[
                const SizedBox(width: 8),
                _CircleIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Tutup',
                  onTap: onClosePressed!,
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
