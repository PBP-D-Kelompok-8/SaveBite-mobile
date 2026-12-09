import 'package:flutter/material.dart';
import 'package:savebite_mobile/request_board/models/request_offer.dart';
import 'package:savebite_mobile/request_board/theme/request_board_tokens.dart';
import 'package:savebite_mobile/request_board/utils/request_formatters.dart';
import 'package:savebite_mobile/request_board/widgets/savebite_board_components.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

/// Kartu penawaran bantuan (`RequestOffer`) yang ditampilkan pada halaman
/// detail bagi pemilik permintaan sesuai Figma (`650:1745`, `650:2215`).
class OfferCard extends StatelessWidget {
  final RequestOffer offer;

  /// Penanda terpilih dihitung dari `offer.id == foodRequest.selectedOfferId`
  /// agar selalu sinkron dengan state terbaru permintaan.
  final bool isSelected;

  /// Menunjukkan apakah permintaan sudah memiliki penawar terpilih lain.
  final bool hasAnySelectedOffer;

  /// Menunjukkan apakah tombol pilih/ganti penawar boleh ditekan
  /// (`request.isActive && !isSubmitting`).
  final bool canSelect;

  final bool isSubmitting;
  final VoidCallback? onSelect;

  const OfferCard({
    super.key,
    required this.offer,
    required this.isSelected,
    required this.hasAnySelectedOffer,
    required this.canSelect,
    this.isSubmitting = false,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final selectButtonLabel = hasAnySelectedOffer
        ? 'Ganti ke penawar ini'
        : 'Pilih penawar';
    final displayName = offer.offeredBy.displayName.isNotEmpty
        ? offer.offeredBy.displayName
        : 'Pengguna #${offer.offeredBy.id}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      decoration: const BoxDecoration(
        color: SaveBiteColors.inkLight,
        borderRadius: RequestBoardRadii.cardBorder,
        border: Border.fromBorderSide(RequestBoardBorders.cardSide),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? SaveBiteColors.accentDarkGreen
                        : SaveBiteColors.paper,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: SaveBiteColors.inkDark,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: isSelected
                        ? SaveBiteColors.inkLight
                        : SaveBiteColors.inkDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SaveBiteColors.inkDark,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Ditawarkan pada ${formatRequestDateTime(offer.createdAt)}',
                        style: TextStyle(
                          color: SaveBiteColors.inkDark.withValues(alpha: 0.72),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (isSelected)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: SaveBiteColors.accentGreen,
                  borderRadius: RequestBoardRadii.controlBorder,
                  border: Border.all(
                    color: SaveBiteColors.inkDark,
                    width: RequestBoardBorders.thickWidth,
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: SaveBiteColors.accentDarkGreen,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Penawar terpilih',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SaveBiteColors.accentDarkGreen,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SaveBiteSolidButton(
                label: selectButtonLabel,
                icon: Icons.how_to_reg_outlined,
                isLoading: isSubmitting,
                backgroundColor: SaveBiteColors.accentDarkGreen,
                foregroundColor: SaveBiteColors.inkLight,
                onPressed: canSelect && !isSubmitting ? onSelect : null,
              ),
          ],
        ),
      ),
    );
  }
}
