import 'package:flutter_test/flutter_test.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';

void main() {
  group('CommunityRecipe', () {
    test('fromJson memetakan kunci snake_case dari DRF', () {
      final recipe = CommunityRecipe.fromJson({
        'id': 7,
        'author': 'alice',
        'title': 'Nasi Goreng',
        'main_ingred': 'Nasi',
        'image_url': 'https://contoh.test/a.jpg',
        'description': 'Enak',
        'ingredients': 'Nasi\nTelur',
        'steps': '1. Tumis',
        'last_edited': '2026-12-06T10:30:00+07:00',
      });

      expect(recipe.id, 7);
      expect(recipe.author, 'alice');
      expect(recipe.title, 'Nasi Goreng');
      expect(recipe.mainIngred, 'Nasi');
      expect(recipe.imageUrl, 'https://contoh.test/a.jpg');
      expect(recipe.lastEdited!.toUtc(), DateTime.utc(2026, 12, 6, 3, 30));
    });

    test('fromJson aman terhadap field null atau tidak ada', () {
      final recipe = CommunityRecipe.fromJson({
        'id': '9',
        'title': 'Tanpa Gambar',
        'image_url': null,
      });

      expect(recipe.id, 9);
      expect(recipe.imageUrl, '');
      expect(recipe.mainIngred, '');
      expect(recipe.lastEdited, isNull);
    });

    test('toJson hanya mengirim field yang boleh ditulis klien', () {
      const recipe = CommunityRecipe(
        id: 3,
        author: 'alice',
        title: 'Sup',
        mainIngred: 'Sayur',
        description: 'Hangat',
        ingredients: 'Sayur',
        steps: '1. Rebus',
      );

      expect(recipe.toJson(), {
        'title': 'Sup',
        'main_ingred': 'Sayur',
        'image_url': '',
        'description': 'Hangat',
        'ingredients': 'Sayur',
        'steps': '1. Rebus',
      });
    });

    test('ingredientLines memecah per baris dan membuang baris kosong', () {
      const recipe = CommunityRecipe(
        title: 't',
        mainIngred: 'm',
        description: 'd',
        ingredients: 'Nasi\r\n\n  Telur  \nKecap',
        steps: 's',
      );

      expect(recipe.ingredientLines, ['Nasi', 'Telur', 'Kecap']);
    });
  });
}
