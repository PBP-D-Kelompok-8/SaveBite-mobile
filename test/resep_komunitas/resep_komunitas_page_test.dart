import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/model/communityRecipe.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_detail.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'recipe_test_helpers.dart';

void main() {
  late SaveBiteSessionClient session;
  late FakeRecipeService service;
  late CommunityRecipeProvider provider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  void arrange({bool loggedIn = false}) {
    session = SaveBiteSessionClient(baseUrl: 'https://example.test');
    if (loggedIn) session.setSession(token: 'tok', username: 'alice');
    service = FakeRecipeService(
      seed: [
        sampleRecipe(id: 1, author: 'alice', title: 'Nasi Goreng Sisa'),
        sampleRecipe(
          id: 2,
          author: 'bob',
          title: 'Tumis Kangkung',
          mainIngred: 'Kangkung',
        ),
      ],
    );
    provider = CommunityRecipeProvider(service: service);
  }

  Future<void> pumpPage(WidgetTester tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(
      buildTestApp(
        session: session,
        provider: provider,
        home: const ResepKomunitasPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('ResepKomunitasPage', () {
    testWidgets('menampilkan resep hasil fetch dari API', (tester) async {
      arrange();
      await pumpPage(tester);

      expect(find.text('Nasi Goreng Sisa'), findsOneWidget);
      expect(find.text('Tumis Kangkung'), findsOneWidget);
      expect(service.fetchCount, 1);
    });

    testWidgets('tombol edit dan hapus hanya muncul untuk pemilik resep',
        (tester) async {
      arrange(loggedIn: true); // login sebagai alice
      await pumpPage(tester);

      expect(find.byKey(const Key('recipe_edit_1')), findsOneWidget);
      expect(find.byKey(const Key('recipe_delete_1')), findsOneWidget);
      expect(find.byKey(const Key('recipe_edit_2')), findsNothing);
      expect(find.byKey(const Key('recipe_delete_2')), findsNothing);
    });

    testWidgets('tamu tidak melihat tombol edit dan hapus', (tester) async {
      arrange();
      await pumpPage(tester);

      expect(find.byKey(const Key('recipe_edit_1')), findsNothing);
      expect(find.byKey(const Key('recipe_delete_1')), findsNothing);
    });

    testWidgets('pencarian memanggil API dengan kata kunci (debounce)',
        (tester) async {
      arrange();
      await pumpPage(tester);

      await tester.enterText(
        find.byKey(const Key('resep_search_field')),
        'kangkung',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(provider.query, 'kangkung');
      expect(find.text('Nasi Goreng Sisa'), findsNothing);
      expect(find.text('Tumis Kangkung'), findsOneWidget);
    });

    testWidgets('menampilkan pesan error dan bisa dicoba lagi', (tester) async {
      arrange();
      service.failLoad = true;
      await pumpPage(tester);

      expect(find.text('Gagal memuat resep.'), findsOneWidget);

      service.failLoad = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Nasi Goreng Sisa'), findsOneWidget);
    });

    testWidgets('tamu menekan tombol bagikan diarahkan ke halaman login',
        (tester) async {
      arrange();
      await pumpPage(tester);

      await tester.tap(find.byKey(const Key('resep_add_fab')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('pemilik menghapus resep setelah konfirmasi', (tester) async {
      arrange(loggedIn: true);
      await pumpPage(tester);

      await tester.tap(find.byKey(const Key('recipe_delete_1')));
      await tester.pumpAndSettle();
      expect(find.text('Hapus resep?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Nasi Goreng Sisa'), findsNothing);
      expect(find.text('Resep berhasil dihapus.'), findsOneWidget);
      expect(service.stored.map((r) => r.id), [2]);
    });

    testWidgets('filter Resep Saya hanya menampilkan resep milik pengguna',
        (tester) async {
      arrange(loggedIn: true);
      await pumpPage(tester);

      await tester.tap(find.byKey(const Key('filter_mine')));
      await tester.pumpAndSettle();

      expect(find.text('Nasi Goreng Sisa'), findsOneWidget);
      expect(find.text('Tumis Kangkung'), findsNothing);
    });
  });

  group('RecipeDetailScreen', () {
    testWidgets('menampilkan data terbaru dari endpoint detail', (tester) async {
      arrange();
      useTallScreen(tester);
      // Versi di server berbeda dari data awal yang dibawa dari daftar.
      await service.updateRecipe(
        sampleRecipe(id: 1, author: 'alice', title: 'Judul Terbaru'),
      );

      await tester.pumpWidget(
        buildTestApp(
          session: session,
          provider: provider,
          home: RecipeDetailScreen(
            recipe: sampleRecipe(id: 1, title: 'Judul Lama'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('detail_title'))).data,
        'Judul Terbaru',
      );
      expect(find.text('Bahan Utama: '), findsOneWidget);
    });

    testWidgets('tombol edit dan hapus hanya untuk pemilik', (tester) async {
      arrange(loggedIn: true);
      useTallScreen(tester);

      await tester.pumpWidget(
        buildTestApp(
          session: session,
          provider: provider,
          home: RecipeDetailScreen(recipe: sampleRecipe(id: 1, author: 'alice')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('detail_edit_button')), findsOneWidget);
      expect(find.byKey(const Key('detail_delete_button')), findsOneWidget);

      await tester.pumpWidget(
        buildTestApp(
          session: session,
          provider: provider,
          home: RecipeDetailScreen(
            key: UniqueKey(),
            recipe: sampleRecipe(id: 2, author: 'bob'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('detail_edit_button')), findsNothing);
    });
  });
}