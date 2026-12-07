import 'package:flutter/material.dart';
import 'package:savebite_mobile/request_board/models/food_request.dart';
import 'package:savebite_mobile/request_board/theme/request_board_tokens.dart';
import 'package:savebite_mobile/request_board/utils/request_formatters.dart';
import 'package:savebite_mobile/request_board/widgets/savebite_board_components.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

/// Mengembalikan label bahasa Indonesia untuk nilai `effectiveStatus`.
String requestStatusLabel(String effectiveStatus) {
  switch (effectiveStatus) {
    case 'pending':
      return 'Pending';
    case 'offered':
      return 'Ditawarkan';
    case 'fulfilled':
      return 'Terpenuhi';
    case 'expired':
      return 'Kedaluwarsa';
    default:
      return effectiveStatus;
  }
}

/// Tag [Hero] konsisten untuk transisi dari [RequestCard] ke halaman detail.
String requestCardHeroTag(int requestId) => 'request-card-hero-$requestId';

/// Badge status beranimasi untuk `effectiveStatus` pada [FoodRequest].
///
/// Mendelegasikan tampilan ke [SaveBiteStatusBadge] sesuai Figma Design System.
class RequestStatusBadge extends StatelessWidget {
  final String effectiveStatus;

  const RequestStatusBadge({super.key, required this.effectiveStatus});

  @override
  Widget build(BuildContext context) {
    return SaveBiteStatusBadge(effectiveStatus: effectiveStatus);
  }
}

/// Kartu interaktif untuk menampilkan ringkasan satu [FoodRequest] di board
/// sesuai desain Figma (`353:923–925`).
class RequestCard extends StatelessWidget {
  final FoodRequest request;
  final VoidCallback? onTap;
  final bool isOwnedByCurrentUser;

  const RequestCard({
    super.key,
    required this.request,
    this.onTap,
    this.isOwnedByCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final ownerLabel = isOwnedByCurrentUser
        ? '${request.owner.displayName} (Anda)'
        : request.owner.displayName;
    final locationLabel = request.location.isNotEmpty
        ? request.location
        : 'Lokasi belum ditentukan';
    final foodSummary =
        '${request.foodItem} · ${formatRequestQuantity(request.quantity)} ${request.unit}';

    return Material(
      color: SaveBiteColors.line,
      shape: const RoundedRectangleBorder(
        borderRadius: RequestBoardRadii.dialogBorder,
        side: RequestBoardBorders.cardSide,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: SaveBiteColors.inkLight.withValues(alpha: 0.14),
        highlightColor: SaveBiteColors.inkLight.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Hero(
                tag: requestCardHeroTag(request.id),
                flightShuttleBuilder:
                    (
                      flightContext,
                      animation,
                      flightDirection,
                      fromHeroContext,
                      toHeroContext,
                    ) {
                      return SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: toHeroContext.widget,
                      );
                    },
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          SaveBiteStatusBadge(
                            effectiveStatus: request.effectiveStatus,
                          ),
                          _OfferCountPill(offerCount: request.offerCount),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        request.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SaveBiteColors.inkLight,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: SaveBiteColors.accentDarkGreen.withValues(alpha: 0.45),
                  borderRadius: RequestBoardRadii.controlBorder,
                  border: Border.all(
                    color: SaveBiteColors.inkLight.withValues(alpha: 0.25),
                    width: RequestBoardBorders.dividerWidth,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.restaurant_outlined,
                      size: 14,
                      color: SaveBiteColors.paper,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        foodSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SaveBiteColors.inkLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _CompactMetaLine(
                icon: Icons.location_on_outlined,
                text: locationLabel,
              ),
              const SizedBox(height: 4),
              _CompactMetaLine(
                icon: Icons.person_outline_rounded,
                text: ownerLabel,
                fontWeight: isOwnedByCurrentUser
                    ? FontWeight.w600
                    : FontWeight.w500,
              ),
              const SizedBox(height: 4),
              _CompactMetaLine(
                icon: Icons.schedule_outlined,
                text:
                    'Batas waktu: ${formatRequestExpiresAt(request.expiresAt)}',
                alpha: 0.85,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfferCountPill extends StatelessWidget {
  final int offerCount;

  const _OfferCountPill({required this.offerCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: SaveBiteColors.accentDarkGreen.withValues(alpha: 0.5),
        borderRadius: RequestBoardRadii.pillBorder,
        border: Border.all(
          color: SaveBiteColors.inkLight.withValues(alpha: 0.35),
          width: RequestBoardBorders.dividerWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.volunteer_activism_outlined,
            size: 13,
            color: SaveBiteColors.paper,
          ),
          const SizedBox(width: 4),
          Text(
            '$offerCount penawaran',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: SaveBiteColors.inkLight,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactMetaLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final FontWeight fontWeight;
  final double alpha;

  const _CompactMetaLine({
    required this.icon,
    required this.text,
    this.fontWeight = FontWeight.w500,
    this.alpha = 0.92,
  });

  @override
  Widget build(BuildContext context) {
    final color = SaveBiteColors.inkLight.withValues(alpha: alpha);
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: fontWeight,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}
