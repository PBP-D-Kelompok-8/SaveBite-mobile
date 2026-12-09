import 'package:flutter/material.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

/// Token warna suplemen khusus modul Request Board yang melengkapi
/// [SaveBiteColors] global tanpa menduplikasi palet utama.
class RequestBoardColors {
  const RequestBoardColors._();

  /// Latar badge/peringatan bernuansa krem hangat untuk status pending & notice.
  static const Color warningSurface = Color(0xFFF3E3B6);

  /// Warna teks/ikon kontras tinggi di atas [warningSurface].
  static const Color warningInk = SaveBiteColors.accentDarkGreen;

  /// Latar tombol aksi destruktif (Hapus) sesuai Figma node `479:1447`.
  static const Color dangerSurface = Color(0xFFFF8888);

  /// Warna teks/ikon kontras tinggi di atas [dangerSurface].
  static const Color dangerInk = SaveBiteColors.inkDark;

  /// Latar badge untuk permintaan yang sudah kedaluwarsa.
  static const Color expiredSurface = Color(0xFFE8E8E3);

  /// Warna teks/ikon untuk status kedaluwarsa di atas [expiredSurface].
  static const Color expiredInk = Color(0xFF343B36);

  /// Gradien tombol Filter pada toolbar Request Board (`667:1985`).
  static const LinearGradient filterButtonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      SaveBiteColors.inkDark,
      SaveBiteColors.accentDarkGreen,
      SaveBiteColors.line,
    ],
  );
}

/// Konstanta radius sudut komponen modul Request Board sesuai Figma (`347:860`).
class RequestBoardRadii {
  const RequestBoardRadii._();

  /// Radius panel formulir utama (`353:926`).
  static const double panel = 32;

  /// Radius kartu permintaan & kartu penawaran (`353:923`, `650:1745`).
  static const double card = 28;

  /// Radius atas modal bottom sheet filter (`667:1985`) dan dialog konfirmasi.
  static const double sheet = 24;

  /// Radius tombol, input, dan kontrol ringkas.
  static const double control = 12;

  /// Radius kapsul penuh untuk status badge pill.
  static const double pill = 999;

  static const BorderRadius panelBorder = BorderRadius.all(
    Radius.circular(panel),
  );
  static const BorderRadius cardBorder = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius dialogBorder = BorderRadius.all(
    Radius.circular(sheet),
  );
  static const BorderRadius sheetTopBorder = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
  static const BorderRadius controlBorder = BorderRadius.all(
    Radius.circular(control),
  );
  static const BorderRadius pillBorder = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// Konstanta ketebalan dan sisi border standar modul Request Board.
class RequestBoardBorders {
  const RequestBoardBorders._();

  static const double thickWidth = 2;
  static const double focusedWidth = 2.2;
  static const double dividerWidth = 1;

  /// Border 2px gelap untuk kartu, dialog, dan tombol outlined utama.
  static const BorderSide cardSide = BorderSide(
    color: SaveBiteColors.inkDark,
    width: thickWidth,
  );

  /// Border 2px olive untuk panel formulir utama.
  static const BorderSide panelSide = BorderSide(
    color: SaveBiteColors.line,
    width: thickWidth,
  );

  /// Border 2px hijau gelap untuk tombol outlined sekunder (mis. Reset).
  static const BorderSide darkAccentSide = BorderSide(
    color: SaveBiteColors.accentDarkGreen,
    width: thickWidth,
  );
}
