import 'package:flutter_test/flutter_test.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';

import 'recipe_test_helpers.dart';

void main() {
  late FakeRecipeService service;
  late CommunityRecipeProvider provider;

  setUp(() {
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
  });

  tearDown(() => provider.dispose());

  test('state awal adalah initial dan daftar kosong', () {
    expect(provider.status, CommunityRecipeStatus.initial);
    expect(provider.recipes, isEmpty);
  });

  test('loadRecipes sukses mengisi daftar dan memberi tahu listener', () async {
    var notifications = 0;
    provider.addListener(() => notifications++);

    await provider.loadRecipes();

    expect(provider.status, CommunityRecipeStatus.success);
    expect(provider.recipes, hasLength(2));
    expect(notifications, greaterThanOrEqualTo(2)); // loading lalu success
  });

  test('loadRecipes gagal menyimpan pesan error', () async {
    service.failLoad = true;

    await provider.loadRecipes();

    expect(provider.status, CommunityRecipeStatus.error);
    expect(provider.errorMessage, 'Gagal memuat resep.');
    expect(provider.recipes, isEmpty);
  });

  test('loadRecipes dengan query menyimpan dan menerapkan pencarian', () async {
    await provider.loadRecipes(query: '  kangkung ');

    expect(provider.query, 'kangkung');
    expect(provider.recipes.map((r) => r.title), ['Tumis Kangkung']);
  });

  test('createRecipe menambahkan resep baru di urutan teratas', () async {
    await provider.loadRecipes();

    final created = await provider.createRecipe(
      sampleRecipe(id: null, title: 'Sup Sayur', mainIngred: 'Sayur'),
    );

    expect(created.id, isNotNull);
    expect(provider.recipes.first.title, 'Sup Sayur');
    expect(provider.recipes, hasLength(3));
  });

  test('updateRecipe mengganti resep dan memindahkannya ke atas', () async {
    await provider.loadRecipes();

    await provider.updateRecipe(
      sampleRecipe(id: 2, author: 'bob', title: 'Tumis Kangkung Pedas'),
    );

    expect(provider.recipes.first.title, 'Tumis Kangkung Pedas');
    expect(provider.recipes, hasLength(2));
  });

  test('deleteRecipe menghapus resep dari daftar', () async {
    await provider.loadRecipes();

    await provider.deleteRecipe(provider.recipes.first);

    expect(provider.recipes, hasLength(1));
    expect(service.stored, hasLength(1));
  });

  test('visibleRecipes memfilter resep milik pengguna saat mineOnly', () async {
    await provider.loadRecipes();
    provider.setMineOnly(true);

    expect(
      provider.visibleRecipes('alice').map((r) => r.title),
      ['Nasi Goreng Sisa'],
    );
    expect(provider.visibleRecipes(null), isEmpty);

    provider.setMineOnly(false);
    expect(provider.visibleRecipes('alice'), hasLength(2));
  });
}