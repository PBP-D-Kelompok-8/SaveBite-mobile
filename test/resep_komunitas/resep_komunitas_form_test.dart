import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_form.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'recipe_test_helpers.dart';

void main() {
  late SaveBiteSessionClient session;
  late FakeRecipeService service;
  late CommunityRecipeProvider provider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    session = SaveBiteSessionClient(baseUrl: 'https://example.test')
      ..setSession(token: 'tok', username: 'alice');
  });

  /// Form dibuka lewat tombol agar `Navigator.pop` punya route di bawahnya.
  Future<void> openForm(
    WidgetTester tester, {
    CommunityRecipe? recipe,
    List<CommunityRecipe> seed = const [],
  }) async {
    useTallScreen(tester);
    service = FakeRecipeService(seed: seed);
    provider = CommunityRecipeProvider(service: service);

    await tester.pumpWidget(
      buildTestApp(
        session: session,
        provider: provider,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => ResepKomunitasForm(recipe: recipe),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> fillValidForm(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('form_title_field')),
      'Tumis Kangkung',
    );
    await tester.enterText(
      find.byKey(const Key('form_main_ingred_field')),
      'Kangkung',
    );
    await tester.enterText(
      find.byKey(const Key('form_description_field')),
      'Kangkung sisa dimasak lagi',
    );
    await tester.enterText(
      find.byKey(const Key('form_ingredients_field')),
      'Kangkung\nBawang putih',
    );
    await tester.enterText(
      find.byKey(const Key('form_steps_field')),
      '1. Tumis bawang\n2. Masukkan kangkung',
    );
  }

  group('ResepKomunitasForm', () {
    testWidgets('menampilkan error validasi saat field wajib kosong', (
      tester,
    ) async {
      await openForm(tester);

      await tester.tap(find.byKey(const Key('form_submit_button')));
      await tester.pump();

      expect(find.text('Judul resep tidak boleh kosong.'), findsOneWidget);
      expect(find.text('Bahan utama tidak boleh kosong.'), findsOneWidget);
      expect(find.text('Deskripsi tidak boleh kosong.'), findsOneWidget);
      expect(find.text('Bahan-bahan tidak boleh kosong.'), findsOneWidget);
      expect(find.text('Langkah memasak tidak boleh kosong.'), findsOneWidget);
      expect(service.stored, isEmpty);
    });

    testWidgets('menolak URL gambar yang tidak valid', (tester) async {
      await openForm(tester);

      await tester.enterText(
        find.byKey(const Key('form_image_url_field')),
        'bukan url',
      );
      await tester.tap(find.byKey(const Key('form_submit_button')));
      await tester.pump();

      expect(
        find.text(
          'Masukkan URL gambar yang valid (diawali http:// atau https://).',
        ),
        findsOneWidget,
      );
    });

    testWidgets('menyimpan resep baru lewat API lalu menutup form', (
      tester,
    ) async {
      await openForm(tester);
      await fillValidForm(tester);

      await tester.tap(find.byKey(const Key('form_submit_button')));
      await tester.pumpAndSettle();

      expect(service.stored, hasLength(1));
      expect(service.stored.first.title, 'Tumis Kangkung');
      expect(find.byKey(const Key('form_title_field')), findsNothing);
      expect(find.text('Resep berhasil dibagikan!'), findsOneWidget);
    });

    testWidgets('menampilkan error validasi dari server di bawah field', (
      tester,
    ) async {
      await openForm(tester);
      // Dipasang setelah openForm karena service dibuat di dalam openForm.
      service.failSaveWith = const CommunityRecipeException(
        'Data resep belum valid.',
        statusCode: 400,
        fieldErrors: {'title': 'Judul sudah dipakai.'},
      );
      await fillValidForm(tester);

      await tester.tap(find.byKey(const Key('form_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Judul sudah dipakai.'), findsOneWidget);
      expect(find.byKey(const Key('form_title_field')), findsOneWidget);
    });

    testWidgets('mode edit mengisi field dan menyimpan perubahan', (
      tester,
    ) async {
      final existing = sampleRecipe(id: 1, title: 'Nasi Goreng Sisa');
      await openForm(tester, recipe: existing, seed: [existing]);

      expect(find.text('Edit Resep'), findsOneWidget);
      expect(find.text('Nasi Goreng Sisa'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('form_title_field')),
        'Nasi Goreng Spesial',
      );
      await tester.tap(find.byKey(const Key('form_submit_button')));
      await tester.pumpAndSettle();

      expect(service.stored.single.title, 'Nasi Goreng Spesial');
      expect(find.text('Resep berhasil diperbarui.'), findsOneWidget);
    });
  });
}
