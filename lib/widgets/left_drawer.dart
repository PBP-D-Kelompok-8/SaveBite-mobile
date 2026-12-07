import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/jurnal_makanan/jurnal_page.dart';
import 'package:savebite_mobile/main.dart';
import 'package:savebite_mobile/request_board/screens/request_board_page.dart';
import 'package:savebite_mobile/food_rescue_planner/screens/food_rescue_plan_page.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_page.dart';
import 'package:savebite_mobile/katalog/screens/katalog_page.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key});

  SaveBiteSessionClient? _maybeWatchSession(BuildContext context) {
    try {
      return context.watch<SaveBiteSessionClient>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _maybeWatchSession(context);
    final isAuthenticated = session?.isAuthenticated ?? false;
    final statusLabel = isAuthenticated
        ? 'Halo, ${session?.currentUsername ?? 'Pengguna'}'
        : 'Mode Tamu';

    return Drawer(
      backgroundColor: SaveBiteColors.paper,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              color: SaveBiteColors.accentDarkGreen,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'SaveBite',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: SaveBiteColors.inkLight,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Food Waste Management',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: SaveBiteColors.inkLight.withValues(alpha: 0.9),
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      isAuthenticated
                          ? Icons.verified_user_rounded
                          : Icons.person_outline_rounded,
                      size: 16,
                      color: isAuthenticated
                          ? SaveBiteColors.accentGreen
                          : SaveBiteColors.inkLight.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: SaveBiteColors.inkLight,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_rounded),
            title: const Text('Beranda'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const MyHomePage(title: 'SaveBite'),
                ),
              );
            },
          ),
          
          ListTile(
            leading: const Icon(Icons.restaurant_menu_rounded),
            title: const Text('Food Rescue Planner'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const FoodRescuePlanPage(),
                ),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.restaurant_rounded),
            title: const Text('Katalog Resep Bahan Sisa'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const KatalogPage()),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.menu_book_rounded),
            title: const Text('Resep Komunitas'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const ResepKomunitasPage()),
              );
            },
          ),
          
          ListTile(
            leading: const Icon(Icons.forum_rounded),
            title: const Text('Request Board'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const RequestBoardPage()),
              );
            },
          ),
          
          ListTile(
            leading: const Icon(Icons.analytics_rounded),
            title: const Text('Jurnal Jejak Makanan'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const JurnalPage()),
              );
            },
          ),
          
          
          // Menu untuk Resep Komunitas
          
          if (session != null) ...[
            const Divider(),
            if (isAuthenticated)
              ListTile(
                key: const Key('drawer_logout_tile'),
                leading: const Icon(Icons.logout_rounded),
                title: const Text('Keluar'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  Navigator.pop(context);
                  await session.logout();
                  messenger?.showSnackBar(
                    const SnackBar(content: Text('Kamu telah keluar.')),
                  );
                },
              )
            else
              ListTile(
                key: const Key('drawer_login_tile'),
                leading: const Icon(Icons.login_rounded),
                title: const Text('Masuk / Daftar'),
                onTap: () {
                  final navigator = Navigator.of(context);
                  navigator.pop();
                  navigator.push(
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  );
                },
              ),
          ],

        ],
      ),
    );
  }
}
