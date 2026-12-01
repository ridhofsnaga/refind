import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Chip status berbentuk pill dengan titik berwarna dan teks status dalam bahasa Indonesia.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.textColor,
    this.showDot = true,
  });

  final String label;
  final Color color;
  final Color? backgroundColor;
  final Color? textColor;
  final bool showDot;

  /// Membuat StatusChip untuk status laporan: active, claimed, resolved, closed.
  factory StatusChip.reportStatus(String status, {bool onLime = false}) {
    switch (status) {
      case 'active':
        return StatusChip(
          label: 'Aktif',
          color: onLime ? AppColors.inkOnLime : AppColors.cyan,
          backgroundColor: onLime
              ? AppColors.inkOnLime.withValues(alpha: 0.12)
              : AppColors.cyan.withValues(alpha: 0.14),
          textColor: onLime ? AppColors.inkOnLime : AppColors.cyan,
        );
      case 'claimed':
        return StatusChip(
          label: 'Diklaim',
          color: onLime ? AppColors.violetDeep : AppColors.violet,
          backgroundColor: onLime
              ? AppColors.violet.withValues(alpha: 0.18)
              : AppColors.violet.withValues(alpha: 0.22),
          textColor: onLime ? AppColors.inkOnLime : const Color(0xFFB79CFF),
        );
      case 'resolved':
        return StatusChip(
          label: 'Selesai',
          color: AppColors.lime,
          backgroundColor: onLime
              ? AppColors.inkOnLime.withValues(alpha: 0.14)
              : AppColors.lime.withValues(alpha: 0.16),
          textColor: onLime ? AppColors.inkOnLime : AppColors.lime,
        );
      case 'closed':
      default:
        return StatusChip(
          label: 'Ditutup',
          color: AppColors.textSecondary,
          backgroundColor: AppColors.textSecondary.withValues(alpha: 0.16),
          textColor: onLime ? AppColors.inkOnLime : AppColors.textSecondary,
        );
    }
  }

  /// Membuat StatusChip untuk tipe laporan: lost / found.
  factory StatusChip.reportType(String type) {
    if (type == 'lost') {
      return StatusChip(
        label: 'Hilang',
        color: AppColors.danger,
        backgroundColor: AppColors.danger.withValues(alpha: 0.16),
        textColor: AppColors.danger,
      );
    }
    return StatusChip(
      label: 'Ditemukan',
      color: AppColors.cyan,
      backgroundColor: AppColors.cyan.withValues(alpha: 0.15),
      textColor: AppColors.cyan,
    );
  }

  /// Membuat StatusChip untuk status klaim: pending, approved, rejected.
  factory StatusChip.claimStatus(String status) {
    switch (status) {
      case 'approved':
        return StatusChip(
          label: 'Disetujui',
          color: AppColors.lime,
          backgroundColor: AppColors.lime.withValues(alpha: 0.16),
          textColor: AppColors.lime,
        );
      case 'rejected':
        return StatusChip(
          label: 'Ditolak',
          color: AppColors.danger,
          backgroundColor: AppColors.danger.withValues(alpha: 0.16),
          textColor: AppColors.danger,
        );
      case 'pending':
      default:
        return StatusChip(
          label: 'Menunggu',
          color: AppColors.amber,
          backgroundColor: AppColors.amber.withValues(alpha: 0.16),
          textColor: AppColors.amber,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? color.withValues(alpha: 0.16);
    final fg = textColor ?? color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall(color: fg).copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
