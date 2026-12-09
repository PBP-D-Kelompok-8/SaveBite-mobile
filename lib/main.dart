import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/screens/register_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/food_rescue_planner/screens/food_rescue_plan_page.dart';
import 'package:savebite_mobile/jurnal_makanan/jurnal_page.dart';
import 'package:savebite_mobile/katalog/screens/katalog_page.dart';
import 'package:savebite_mobile/request_board/providers/request_board_provider.dart';
import 'package:savebite_mobile/request_board/screens/request_board_page.dart';
import 'package:savebite_mobile/request_board/services/request_board_service.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_page.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';
import 'package:savebite_mobile/widgets/savebite_chrome.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SaveBiteSessionClient>(
          create: (_) => SaveBiteSessionClient()..restoreSession(),
        ),
        ProxyProvider<SaveBiteSessionClient, RequestBoardService>(
          update: (_, sessionClient, _) =>
              RequestBoardService(sessionClient: sessionClient),
        ),
        ChangeNotifierProxyProvider<RequestBoardService, RequestBoardProvider>(
          create: (context) => RequestBoardProvider(
            service: context.read<RequestBoardService>(),
          ),
          update: (_, service, previous) =>
              previous ?? RequestBoardProvider(service: service),
        ),
        ChangeNotifierProvider<CommunityRecipeProvider>(
          create: (context) => CommunityRecipeProvider(
            service: CommunityRecipeService(
              sessionClient: context.read<SaveBiteSessionClient>(),
            ),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'SaveBite',
        debugShowCheckedModeBanner: false,
        theme: SaveBiteTheme.build(),
        home: const MyHomePage(title: 'SaveBite'),
      ),
    );
  }
}

/// Halaman Landing SaveBite yang diselaraskan dengan desain Figma
/// (`Mobile - Landing`, node `55:2479`).
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final _featuresKey = GlobalKey();

  void _scrollToFeatures() {
    final targetContext = _featuresKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    }
  }

  void _openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SaveBiteSessionClient>();

    return Scaffold(
      backgroundColor: SaveBiteColors.paper,
      appBar: AppBar(
        title: SvgPicture.asset(
          'assets/images/savebite_logo.svg',
          width: 133.313,
          height: 28.097,
          fit: BoxFit.contain,
          semanticsLabel: 'SaveBite Logo',
        ),
      ),
      drawer: const LeftDrawer(),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeroSection(session),
                  _buildStepsSection(),
                  _buildFeaturesSection(session),
                  _buildBottomCtaSection(session),
                  const SizedBox(height: 36),
                  const SaveBiteFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(SaveBiteSessionClient session) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SvgPicture.asset(
                'assets/images/savebite_logo_light.svg',
                width: 246.722,
                height: 52,
                fit: BoxFit.contain,
                semanticsLabel: 'SaveBite',
              ),
              const SizedBox(height: 9),
              const Text(
                'Less Waste, More Taste!',
                style: TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Image.asset(
                  'assets/images/hero_food_waste.png',
                  width: 244,
                  height: 242,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'SaveBite adalah platform untuk mengurangi food waste dengan menyelamatkan bahan makanan tersisa, menemukan resep kreatif, dan berbagi makanan bersama komunitas. Setiap langkah kecil berarti untuk masa depan yang lebih berkelanjutan.',
                style: TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SaveBiteGradientButton(
                    key: const Key('landing_join_button'),
                    label: session.isAuthenticated
                        ? 'Buka Planner'
                        : 'Join SaveBite',
                    borderRadius: 12,
                    fontSize: 16,
                    onPressed: () {
                      if (session.isAuthenticated) {
                        _openPage(const FoodRescuePlanPage());
                      } else {
                        _openPage(const RegisterPage());
                      }
                    },
                  ),
                  FilledButton(
                    key: const Key('landing_explore_button'),
                    onPressed: _scrollToFeatures,
                    style: FilledButton.styleFrom(
                      backgroundColor: SaveBiteColors.accentBlue,
                      foregroundColor: SaveBiteColors.inkLight,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    child: const Text(
                      'Explore More',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepsSection() {
    return Container(
      width: double.infinity,
      color: SaveBiteColors.accentDarkGreen,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            children: [
              const Text(
                'Selamatkan Makanan,\nMulai dari Sini',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: SaveBiteColors.inkLight,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 28),
              _StepRow(
                icon: SvgPicture.asset(
                  'assets/images/step_search.svg',
                  width: 47,
                  height: 47,
                ),
                wrapInCircle: false,
                title: '1. Cari',
                description:
                    'Temukan makanan dan resep\nyang bisa diselamatkan.',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SvgPicture.asset(
                  'assets/images/icon_arrow_down.svg',
                  width: 32,
                  height: 32,
                ),
              ),
              _StepRow(
                icon: SvgPicture.asset(
                  'assets/images/step_heart.svg',
                  width: 26,
                  height: 26,
                ),
                title: '2. Selamatkan',
                description: 'Buat rencana sebelum makanan terbuang.',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SvgPicture.asset(
                  'assets/images/icon_arrow_down.svg',
                  width: 32,
                  height: 32,
                ),
              ),
              _StepRow(
                icon: SvgPicture.asset(
                  'assets/images/step_clipboard.svg',
                  width: 24,
                  height: 24,
                ),
                title: '3. Catat',
                description: 'Lacak makanan yang berhasil kamu selamatkan.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturesSection(SaveBiteSessionClient session) {
    return Center(
      key: _featuresKey,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
          child: Column(
            children: [
              const Text(
                'Semua yang Kamu Butuhkan untuk\nMenyelamatkan Makanan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: SaveBiteColors.accentDarkGreen,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 20),
              _FeatureCard(
                icon: SvgPicture.asset(
                  'assets/images/feature_todo.svg',
                  width: 28,
                  height: 28,
                ),
                title: 'Food Rescue Planner',
                description: 'Rencanakan penyelamatan makanan dengan target dan metode aksi.',
                onTap: () {
                  if (session.isAuthenticated) {
                    _openPage(const FoodRescuePlanPage());
                  } else {
                    _openPage(const LoginPage());
                  }
                },
              ),
              const SizedBox(height: 12),
              _FeatureCard(
                icon: Image.asset(
                  'assets/images/feature_pot.png',
                  width: 28,
                  height: 28,
                ),
                title: 'Katalog Resep',
                description: 'Temukan resep dari bahan yang hampir kadaluarsa.',
                onTap: () => _openPage(const KatalogPage()),
              ),
              const SizedBox(height: 12),
              _FeatureCard(
                icon: SvgPicture.asset(
                  'assets/images/feature_users.svg',
                  width: 28,
                  height: 28,
                ),
                title: 'Resep Komunitas',
                description:
                    'Bagikan dan temukan resep kreasi dari pengguna lain.',
                onTap: () => _openPage(const ResepKomunitasPage()),
              ),
              const SizedBox(height: 12),
              _FeatureCard(
                icon: SvgPicture.asset(
                  'assets/images/feature_handshake.svg',
                  width: 28,
                  height: 28,
                ),
                title: 'Food Rescue Request Board',
                description: 'Posting atau temukan permintaan bahan makanan dari komunitas.',
                onTap: () => _openPage(const RequestBoardPage()),
              ),
              const SizedBox(height: 12),
              _FeatureCard(
                icon: SvgPicture.asset(
                  'assets/images/feature_clipboard.svg',
                  width: 28,
                  height: 28,
                ),
                title: 'Jurnal Jejak Makanan',
                description: 'Catat makanan yang berhasil diselamatkan atau terbuang dan lihat progresmu.',
                onTap: () => _openPage(const JurnalPage()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomCtaSection(SaveBiteSessionClient session) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              color: SaveBiteColors.accentDarkGreen,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text(
                  'Siap Menyelamatkan\nMakanan Hari Ini?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SaveBiteColors.inkLight,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Mulai dari langkah kecil, selamatkan lebih banyak makanan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SaveBiteColors.inkLight.withValues(alpha: 0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('landing_start_button'),
                  onPressed: () {
                    if (session.isAuthenticated) {
                      _openPage(const FoodRescuePlanPage());
                    } else {
                      _openPage(const LoginPage());
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: SaveBiteColors.accentGreen,
                    foregroundColor: SaveBiteColors.inkLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Mulai Sekarang',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      SvgPicture.asset(
                        'assets/images/icon_arrow_right.svg',
                        width: 18,
                        height: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.icon,
    required this.title,
    required this.description,
    this.wrapInCircle = true,
  });

  final Widget icon;
  final String title;
  final String description;
  final bool wrapInCircle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (wrapInCircle)
          Container(
            width: 47,
            height: 47,
            decoration: const BoxDecoration(
              color: SaveBiteColors.inkLight,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: icon,
          )
        else
          icon,
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: SaveBiteColors.inkLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  color: SaveBiteColors.inkLight.withValues(alpha: 0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final Widget icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SaveBiteColors.inkLight,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              SizedBox(width: 32, height: 32, child: Center(child: icon)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: SaveBiteColors.inkDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: TextStyle(
                        color: SaveBiteColors.inkDark.withValues(alpha: 0.8),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
