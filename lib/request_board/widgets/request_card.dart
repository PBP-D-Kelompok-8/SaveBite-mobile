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

  const RequestStatusBadge({
    super.key,
    required this.effectiveStatus,
  });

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
    final description = request.description.trim();

    return Material(
      color: SaveBiteColors.line,
      shape: const RoundedRectangleBorder(
        borderRadius: RequestBoardRadii.cardBorder,
        side: RequestBoardBorders.cardSide,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: SaveBiteColors.inkLight.withValues(alpha: 0.14),
        highlightColor: SaveBiteColors.inkLight.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Hero(
                tag: requestCardHeroTag(request.id),
                flightShuttleBuilder: (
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
                      SaveBiteStatusBadge(
                        effectiveStatus: request.effectiveStatus,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        request.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SaveBiteColors.inkLight,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _CardInfoRow(
                label: 'Bahan',
                value: request.foodItem,
              ),
              _CardInfoRow(
                label: 'Jumlah',
                value:
                    '${formatRequestQuantity(request.quantity)} ${request.unit}',
              ),
              _CardInfoRow(
                label: 'Pemohon',
                value: ownerLabel,
              ),
              _CardInfoRow(
                label: 'Penawaran',
                value: '${request.offerCount} penawaran',
              ),
              _CardInfoRow(
                label: 'Lokasi',
                value: locationLabel,
                showDivider: description.isNotEmpty,
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: SaveBiteColors.inkLight.withValues(alpha: 0.92),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Divider(
                height: 1,
                thickness: RequestBoardBorders.dividerWidth,
                color: SaveBiteColors.inkLight.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 15,
                    color: SaveBiteColors.inkLight.withValues(alpha: 0.9),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Batas waktu: ${formatRequestExpiresAt(request.expiresAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: SaveBiteColors.inkLight.withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Dibuat · ${formatRequestDateTime(request.createdAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: SaveBiteColors.inkLight.withValues(alpha: 0.78),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool showDivider;

  const _CardInfoRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: SaveBiteColors.inkLight.withValues(alpha: 0.25),
                  width: RequestBoardBorders.dividerWidth,
                ),
              ),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: SaveBiteColors.inkLight.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SaveBiteColors.inkLight,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
