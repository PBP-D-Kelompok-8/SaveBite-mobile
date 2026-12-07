import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/request_board/theme/request_board_tokens.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

/// Tombol aksi gradien berikon kustom untuk CTA non-login pada modul Request
/// Board (mis. *Buat Permintaan*, *Tawarkan Bantuan*, *Simpan Permintaan*).
///
/// Untuk CTA login tamu, gunakan [SaveBiteGradientButton] global dari
/// `lib/widgets/savebite_chrome.dart`.
class SaveBiteBoardGradientButton extends StatelessWidget {
  const SaveBiteBoardGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
    this.gradient = SaveBiteColors.primaryButtonGradient,
    this.borderRadius = RequestBoardRadii.control,
    this.fontSize = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final Gradient gradient;
  final double borderRadius;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final radius = BorderRadius.circular(borderRadius);

    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: Ink(
          width: fullWidth ? double.infinity : null,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: radius,
          ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Padding(
                padding: padding,
                child: Row(
                  mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isLoading) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            SaveBiteColors.inkLight,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else if (icon != null) ...[
                      Icon(
                        icon,
                        size: 18,
                        color: SaveBiteColors.inkLight,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SaveBiteColors.inkLight,
                          fontSize: fontSize,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol gradien ringkas untuk membuka Modal Bottom Sheet Filter (`667:1985`).
class SaveBiteFilterGradientButton extends StatelessWidget {
  const SaveBiteFilterGradientButton({
    super.key,
    required this.onPressed,
    this.label = 'Filter',
    this.icon = Icons.filter_alt_outlined,
    this.hasActiveFilter = false,
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData icon;
  final bool hasActiveFilter;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: Material(
        color: Colors.transparent,
        borderRadius: RequestBoardRadii.controlBorder,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: RequestBoardColors.filterButtonGradient,
            borderRadius: RequestBoardRadii.controlBorder,
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: RequestBoardRadii.controlBorder,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: SaveBiteColors.inkLight,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: const TextStyle(
                        color: SaveBiteColors.inkLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    if (hasActiveFilter) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: SaveBiteColors.accentGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol aksi sekunder solid bernuansa hijau gelap (`accentDarkGreen`).
class SaveBiteSolidButton extends StatelessWidget {
  const SaveBiteSolidButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
    this.backgroundColor = SaveBiteColors.accentDarkGreen,
    this.foregroundColor = SaveBiteColors.inkLight,
    this.borderRadius = RequestBoardRadii.control,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final Color backgroundColor;
  final Color foregroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final button = FilledButton(
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        disabledBackgroundColor: backgroundColor.withValues(alpha: 0.5),
        disabledForegroundColor: foregroundColor.withValues(alpha: 0.8),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: _SaveBiteButtonContent(
        label: label,
        icon: icon,
        isLoading: isLoading,
        foregroundColor: foregroundColor,
      ),
    );

    if (!fullWidth) {
      return button;
    }

    return SizedBox(width: double.infinity, child: button);
  }
}

/// Tombol aksi outlined dengan border 2px (`accentDarkGreen` atau `inkDark`).
class SaveBiteOutlinedButton extends StatelessWidget {
  const SaveBiteOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.borderColor = SaveBiteColors.accentDarkGreen,
    this.foregroundColor = SaveBiteColors.accentDarkGreen,
    this.backgroundColor,
    this.borderRadius = RequestBoardRadii.control,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final Color borderColor;
  final Color foregroundColor;
  final Color? backgroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final button = OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        disabledForegroundColor: foregroundColor.withValues(alpha: 0.5),
        side: BorderSide(
          color: enabled ? borderColor : borderColor.withValues(alpha: 0.45),
          width: RequestBoardBorders.thickWidth,
        ),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: _SaveBiteButtonContent(
        label: label,
        icon: icon,
        isLoading: isLoading,
        foregroundColor: foregroundColor,
      ),
    );

    if (!fullWidth) {
      return button;
    }

    return SizedBox(width: double.infinity, child: button);
  }
}

/// Tombol aksi destruktif (`#FF8888` / `#362F22`) sesuai Figma node `479:1447`.
class SaveBiteDangerButton extends StatelessWidget {
  const SaveBiteDangerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.borderRadius = RequestBoardRadii.control,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final button = FilledButton(
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        backgroundColor: RequestBoardColors.dangerSurface,
        foregroundColor: RequestBoardColors.dangerInk,
        disabledBackgroundColor:
            RequestBoardColors.dangerSurface.withValues(alpha: 0.5),
        disabledForegroundColor:
            RequestBoardColors.dangerInk.withValues(alpha: 0.6),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          side: BorderSide(
            color: enabled
                ? SaveBiteColors.inkDark
                : SaveBiteColors.inkDark.withValues(alpha: 0.4),
            width: RequestBoardBorders.thickWidth,
          ),
        ),
      ),
      child: _SaveBiteButtonContent(
        label: label,
        icon: icon,
        isLoading: isLoading,
        foregroundColor: RequestBoardColors.dangerInk,
      ),
    );

    if (!fullWidth) {
      return button;
    }

    return SizedBox(width: double.infinity, child: button);
  }
}

class _SaveBiteButtonContent extends StatelessWidget {
  const _SaveBiteButtonContent({
    required this.label,
    required this.foregroundColor,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final Color foregroundColor;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: 18),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

/// Pill status badge berikon sesuai Design System Figma Request Board
/// (`Pending`, `Ditawarkan`, `Terpenuhi`, `Kedaluwarsa`).
class SaveBiteStatusBadge extends StatelessWidget {
  const SaveBiteStatusBadge({
    super.key,
    required this.effectiveStatus,
  });

  final String effectiveStatus;

  @override
  Widget build(BuildContext context) {
    final (
      String label,
      IconData icon,
      Color backgroundColor,
      Color foregroundColor,
    ) = switch (effectiveStatus) {
      'pending' => (
          'Pending',
          Icons.schedule_rounded,
          RequestBoardColors.warningSurface,
          RequestBoardColors.warningInk,
        ),
      'offered' => (
          'Ditawarkan',
          Icons.volunteer_activism_outlined,
          SaveBiteColors.accentGreen,
          SaveBiteColors.accentDarkGreen,
        ),
      'fulfilled' => (
          'Terpenuhi',
          Icons.check_circle_outline_rounded,
          SaveBiteColors.accentDarkGreen,
          SaveBiteColors.inkLight,
        ),
      'expired' => (
          'Kedaluwarsa',
          Icons.event_busy_outlined,
          RequestBoardColors.expiredSurface,
          RequestBoardColors.expiredInk,
        ),
      _ => (
          effectiveStatus,
          Icons.info_outline_rounded,
          SaveBiteColors.inkLight,
          SaveBiteColors.inkDark,
        ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: RequestBoardRadii.pillBorder,
        border: Border.all(
          color: SaveBiteColors.inkDark,
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: foregroundColor,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menampilkan dialog konfirmasi penghapusan bergaya Figma (`479:1447`) dengan
/// latar `inkLight`, border 2px `inkDark`, tombol *Batal* outlined, dan tombol
/// *Hapus* `#FF8888`.
///
/// Mengembalikan `true` jika pengguna mengonfirmasi penghapusan.
Future<bool> showSaveBiteDeleteDialog(
  BuildContext context, {
  String title = 'Hapus Permintaan?',
  required String message,
  String cancelLabel = 'Batal',
  String confirmLabel = 'Hapus',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: SaveBiteColors.inkLight,
      shape: const RoundedRectangleBorder(
        borderRadius: RequestBoardRadii.dialogBorder,
        side: RequestBoardBorders.cardSide,
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: RequestBoardColors.dangerSurface,
                      borderRadius: RequestBoardRadii.controlBorder,
                      border: Border.all(
                        color: SaveBiteColors.inkDark,
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: RequestBoardColors.dangerInk,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: SaveBiteColors.inkDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                message,
                style: const TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 10,
                children: [
                  SaveBiteOutlinedButton(
                    label: cancelLabel,
                    borderColor: SaveBiteColors.inkDark,
                    foregroundColor: SaveBiteColors.inkDark,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                  SaveBiteDangerButton(
                    label: confirmLabel,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  return result == true;
}

/// Mengambil [SaveBiteSessionClient] dari [Provider] bila tersedia di tree.
SaveBiteSessionClient? _findSessionClient(BuildContext context) {
  try {
    return context.read<SaveBiteSessionClient>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// Membuka alur login untuk modul Request Board.
///
/// Jika [onNavigateToLogin] disuplai (misalnya dari widget test atau pemanggil
/// kustom), callback tersebut dipanggil langsung. Jika `null`, helper membuka
/// [LoginPage] global sambil memastikan [SaveBiteSessionClient] tersedia di
/// [Provider] tree.
Future<bool> openRequestBoardLogin(
  BuildContext context, {
  VoidCallback? onNavigateToLogin,
  SaveBiteSessionClient? sessionClient,
}) async {
  if (onNavigateToLogin != null) {
    onNavigateToLogin();
    return sessionClient?.isAuthenticated ?? false;
  }

  final contextSession = _findSessionClient(context);
  final effectiveSession = sessionClient ?? contextSession;
  final hasMatchingProvider =
      effectiveSession != null && identical(contextSession, effectiveSession);

  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) {
        if (hasMatchingProvider) {
          return const LoginPage();
        }
        if (effectiveSession != null) {
          return ChangeNotifierProvider<SaveBiteSessionClient>.value(
            value: effectiveSession,
            child: const LoginPage(),
          );
        }
        return ChangeNotifierProvider<SaveBiteSessionClient>(
          create: (_) => SaveBiteSessionClient(),
          child: const LoginPage(),
        );
      },
    ),
  );

  return result == true || (effectiveSession?.isAuthenticated ?? false);
}
