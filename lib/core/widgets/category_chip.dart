import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Chip kategori berbentuk pill; ketika aktif terisi warna ungu/lime.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.useLimeWhenSelected = false,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool useLimeWhenSelected;

  @override
  Widget build(BuildContext context) {
    final activeBg = useLimeWhenSelected ? AppColors.lime : AppColors.violet;
    final activeFg = useLimeWhenSelected ? AppColors.inkOnLime : Colors.white;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected ? activeBg : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: isSelected
                ? activeBg
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: isSelected ? activeFg : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: AppTextStyles.labelMedium(
                    color: isSelected ? activeFg : AppColors.textSecondary,
                  ).copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
