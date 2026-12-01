import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Kartu statistik bento dengan warna latar lime atau violet.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    this.icon,
    this.isViolet = false,
    this.isSurface = false,
    this.trailing,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData? icon;
  final bool isViolet;
  final bool isSurface;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Color bg = isSurface
        ? AppColors.surface
        : (isViolet ? AppColors.violet : AppColors.lime);
    final Color fg = isSurface
        ? AppColors.textPrimary
        : (isViolet ? Colors.white : AppColors.inkOnLime);
    final Color subFg = isSurface
        ? AppColors.textSecondary
        : (isViolet
            ? Colors.white.withValues(alpha: 0.85)
            : AppColors.inkOnLime.withValues(alpha: 0.78));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg,
        gradient: isViolet
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.violet, AppColors.violetDeep],
              )
            : null,
        borderRadius: BorderRadius.circular(24),
        border: isSurface
            ? Border.all(color: Colors.white.withValues(alpha: 0.06))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall(color: subFg).copyWith(
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailing != null)
                trailing!
              else if (icon != null)
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 16, color: fg),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTextStyles.statNumber(color: fg).copyWith(fontSize: 36),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall(color: subFg),
          ),
        ],
      ),
    );
  }
}
