import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/screens/register_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/food_rescue_planner/screens/food_rescue_plan_page.dart';
import 'package:savebite_mobile/jurnal_makanan/jurnal_page.dart';
import 'package:savebite_mobile/katalog/screens/katalog_page.dart';
import 'package:savebite_mobile/main.dart';
import 'package:savebite_mobile/request_board/screens/request_board_page.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_page.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

/// Logo resmi SaveBite yang diekspor dari Figma Design System.
class SaveBiteLogo extends StatelessWidget {
  const SaveBiteLogo({
    super.key,
    this.width = 133.313,
    this.height = 28.097,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/savebite_logo.svg',
      width: width,
      height: height,
      fit: BoxFit.contain,
      semanticsLabel: 'SaveBite Logo',
    );
  }
}

/// Tombol utama bergradien sesuai token `gradient-button` di Figma
/// (`#362F22` -> `#556F30` -> `#A2B448`).
class SaveBiteGradientButton extends StatelessWidget {
  const SaveBiteGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.borderRadius = 12,
    this.fontSize = 18,
    this.showIcon = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double borderRadius;
  final double fontSize;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    return Opacity(
      opacity: enabled ? 1.0 : 0.7,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: SaveBiteColors.primaryButtonGradient,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(borderRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          SaveBiteColors.inkLight,
                        ),
                      ),
                    )
                  else if (showIcon) ...[
                    SvgPicture.asset(
                      'assets/images/icon_login.svg',
                      width: 18,
                      height: 18,
                      colorFilter: const ColorFilter.mode(
                        SaveBiteColors.inkLight,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (!isLoading)
                    Text(
                      label,
                      style: TextStyle(
                        color: SaveBiteColors.inkLight,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Navbar atas + dropdown menu mobile sesuai komponen `Navbar` (`37:419`) di Figma.
class SaveBiteNavbar extends StatefulWidget {
  const SaveBiteNavbar({
    super.key,
    this.activeRoute,
  });

  /// Identifier halaman aktif (`home`, `planner`, `resep`, `komunitas`, `request`, `jurnal`, `login`, `register`).
  final String? activeRoute;

  @override
  State<SaveBiteNavbar> createState() => _SaveBiteNavbarState();
}

class _SaveBiteNavbarState extends State<SaveBiteNavbar> {
  bool _isExpanded = false;

  SaveBiteSessionClient? _maybeWatchSession(BuildContext context) {
    try {
      return context.watch<SaveBiteSessionClient>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _navigateTo(Widget page, {bool replace = true}) {
    setState(() => _isExpanded = false);
    final navigator = Navigator.of(context);
    if (replace) {
      navigator.pushReplacement(MaterialPageRoute(builder: (_) => page));
    } else {
      navigator.push(MaterialPageRoute(builder: (_) => page));
    }
  }

  void _goHome() {
    setState(() => _isExpanded = false);
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    } else {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const MyHomePage(title: 'SaveBite')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _maybeWatchSession(context);
    final isAuthenticated = session?.isAuthenticated ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: SaveBiteColors.accentDarkGreen,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  MouseRegion(
                    cursor: widget.activeRoute == 'home'
                        ? SystemMouseCursors.basic
                        : SystemMouseCursors.click,
                    child: GestureDetector(
                      key: const Key('navbar_logo'),
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.activeRoute == 'home' ? null : _goHome,
                      child: const SaveBiteLogo(),
                    ),
                  ),
                  InkWell(
                    key: const Key('navbar_menu_toggle'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        _isExpanded = !_isExpanded;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: SvgPicture.asset(
                        _isExpanded
                            ? 'assets/images/icon_chevron_up.svg'
                            : 'assets/images/icon_chevron_down.svg',
                        width: 24,
                        height: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 200),
          crossFadeState: _isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Container(
              key: const Key('navbar_dropdown_panel'),
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: SaveBiteColors.accentDarkGreen,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: SaveBiteColors.inkDark.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NavItem(
                    label: 'Planner',
                    isActive: widget.activeRoute == 'planner',
                    onTap: () => _navigateTo(const FoodRescuePlanPage()),
                  ),
                  _NavItem(
                    label: 'Resep',
                    isActive: widget.activeRoute == 'resep',
                    onTap: () => _navigateTo(const KatalogPage()),
                  ),
                  _NavItem(
                    label: 'Komunitas',
                    isActive: widget.activeRoute == 'komunitas',
                    onTap: () => _navigateTo(const ResepKomunitasPage()),
                  ),
                  _NavItem(
                    label: 'Request',
                    isActive: widget.activeRoute == 'request',
                    onTap: () => _navigateTo(const RequestBoardPage()),
                  ),
                  _NavItem(
                    label: 'Jurnal',
                    isActive: widget.activeRoute == 'jurnal',
                    onTap: () => _navigateTo(const JurnalPage()),
                  ),
                  if (session != null) ...[
                    const SizedBox(height: 8),
                    if (isAuthenticated) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_user_rounded,
                              size: 16,
                              color: SaveBiteColors.accentGreen,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Halo, ${session.currentUsername ?? 'Pengguna'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: SaveBiteColors.inkLight,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      OutlinedButton(
                        key: const Key('navbar_logout_button'),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.maybeOf(context);
                          setState(() => _isExpanded = false);
                          await session.logout();
                          messenger?.showSnackBar(
                            const SnackBar(
                              content: Text('Kamu telah keluar.'),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SaveBiteColors.inkLight,
                          side: const BorderSide(
                            color: SaveBiteColors.inkLight,
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text(
                          'Keluar',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ] else ...[
                      FilledButton(
                        key: const Key('navbar_login_button'),
                        onPressed: widget.activeRoute == 'login'
                            ? () => setState(() => _isExpanded = false)
                            : () => _navigateTo(
                                  const LoginPage(),
                                  replace: false,
                                ),
                        style: FilledButton.styleFrom(
                          backgroundColor: SaveBiteColors.accentBlue,
                          foregroundColor: SaveBiteColors.inkLight,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        key: const Key('navbar_register_button'),
                        onPressed: widget.activeRoute == 'register'
                            ? () => setState(() => _isExpanded = false)
                            : () => _navigateTo(
                                  const RegisterPage(),
                                  replace: false,
                                ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SaveBiteColors.inkLight,
                          side: const BorderSide(
                            color: SaveBiteColors.inkLight,
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text(
                          'Daftar',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          label,
          style: TextStyle(
            color: isActive
                ? SaveBiteColors.accentGreen
                : SaveBiteColors.inkLight,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Footer resmi SaveBite sesuai Figma (`61:2684`).
class SaveBiteFooter extends StatelessWidget {
  const SaveBiteFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: SaveBiteColors.accentDarkGreen,
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SaveBiteLogo(width: 160, height: 33.722),
          SizedBox(height: 15),
          Text(
            '© 2026 SaveBite. Fakultas Ilmu Komputer, Universitas Indonesia',
            style: TextStyle(
              color: SaveBiteColors.inkLight,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
