import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_formatter.dart';
import 'status_chip.dart';

/// Kartu bento laporan barang untuk grid 2 kolom di Dashboard.
/// Mendukung varian highlight lime (untuk kartu utama/terpilih).
class ItemCard extends StatefulWidget {
  const ItemCard({
    super.key,
    required this.title,
    required this.type,
    required this.status,
    required this.categoryName,
    required this.location,
    required this.incidentDate,
    required this.onTap,
    this.imageUrl,
    this.isHighlighted = false,
    this.claimCount = 0,
  });

  final String title;
  final String type;
  final String status;
  final String categoryName;
  final String location;
  final DateTime incidentDate;
  final String? imageUrl;
  final bool isHighlighted;
  final int claimCount;
  final VoidCallback onTap;

  @override
  State<ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<ItemCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isHighlighted ? AppColors.lime : AppColors.surface;
    final primaryText =
        widget.isHighlighted ? AppColors.inkOnLime : AppColors.textPrimary;
    final secondaryText = widget.isHighlighted
        ? AppColors.inkOnLime.withValues(alpha: 0.72)
        : AppColors.textSecondary;
    final iconBg = widget.isHighlighted
        ? AppColors.inkOnLime.withValues(alpha: 0.12)
        : AppColors.surfaceElevated;
    final iconColor =
        widget.isHighlighted ? AppColors.inkOnLime : AppColors.cyan;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
            border: widget.isHighlighted
                ? null
                : Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris atas: ikon kategori + status/tipe chip
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      AppConstants.categoryIcon(widget.categoryName),
                      size: 18,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (widget.isHighlighted)
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.inkOnLime,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.north_east_rounded,
                        size: 16,
                        color: AppColors.lime,
                      ),
                    )
                  else
                    Flexible(child: StatusChip.reportType(widget.type)),
                ],
              ),
              const SizedBox(height: 12),

              // Thumbnail foto barang
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 92,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: widget.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            color: widget.isHighlighted
                                ? AppColors.inkOnLime.withValues(alpha: 0.1)
                                : AppColors.surfaceElevated,
                          ),
                          errorWidget: (_, _, _) => _imageFallback(),
                        )
                      else
                        _imageFallback(),
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.midnight.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.photo_camera_outlined,
                                size: 11,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.type == 'found'
                                    ? 'Bukti Fisik'
                                    : 'Foto Barang',
                                style: AppTextStyles.labelSmall(
                                  color: AppColors.textPrimary,
                                ).copyWith(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Chip status
              StatusChip.reportStatus(
                widget.status,
                onLime: widget.isHighlighted,
              ),
              const SizedBox(height: 8),

              // Judul barang (maks 2 baris)
              Text(
                widget.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardTitle(color: primaryText)
                    .copyWith(fontSize: 15),
              ),
              const SizedBox(height: 4),

              // Lokasi
              Text(
                widget.location,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall(color: secondaryText),
              ),
              const SizedBox(height: 10),

              // Footer tanggal + panah atau indikator klaim
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 12,
                          color: secondaryText,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            DateFormatter.formatCompact(widget.incidentDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall(color: secondaryText),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (widget.claimCount > 0)
                    Text(
                      '${widget.claimCount} klaim',
                      style: AppTextStyles.labelSmall(
                        color: widget.isHighlighted
                            ? AppColors.inkOnLime
                            : AppColors.lime,
                      ).copyWith(fontWeight: FontWeight.w700),
                    )
                  else
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: secondaryText,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: widget.isHighlighted
          ? AppColors.inkOnLime.withValues(alpha: 0.1)
          : AppColors.surfaceElevated,
      child: Center(
        child: Icon(
          AppConstants.categoryIcon(widget.categoryName),
          size: 32,
          color: widget.isHighlighted
              ? AppColors.inkOnLime.withValues(alpha: 0.45)
              : AppColors.textSecondary.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
