import 'package:flutter_test/flutter_test.dart';
import 'package:savebite_mobile/katalog/models/recipe.dart';
import 'package:savebite_mobile/katalog/models/saved_recipe.dart';

void main() {
  group('RecipeSummary', () {
    test('parses JSON with and without matches and builds subtitle', () {
      final withMatches = RecipeSummary.fromJson({
        'meal_id': '52772',
        'name': 'Teriyaki Chicken Casserole',
        'thumbnail':
            'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
        'category': 'Chicken',
        'area': 'Japanese',
        'matches': 2,
      });

      expect(withMatches.mealId, '52772');
      expect(withMatches.name, 'Teriyaki Chicken Casserole');
      expect(withMatches.subtitle, 'Chicken • Japanese');
      expect(withMatches.matches, 2);

      final withoutMatches = RecipeSummary.fromJson({
        'meal_id': '52802',
        'name': 'Fish Pie',
        'thumbnail': '',
        'category': 'Seafood',
        'area': '',
      });

      expect(withoutMatches.matches, isNull);
      expect(withoutMatches.subtitle, 'Seafood');
    });
  });

  group('RecipeDetail', () {
    test('parses detail fields and updates bookmark state with copyWith', () {
      final detail = RecipeDetail.fromJson({
        'meal_id': '52772',
        'name': 'Teriyaki Chicken Casserole',
        'thumbnail':
            'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
        'category': 'Chicken',
        'area': 'Japanese',
        'instructions': 'Cook chicken until tender.',
        'tags': ['Meat', 'Casserole'],
        'youtube': 'https://www.youtube.com/watch?v=4aZr5hZXP_s',
        'source': 'https://example.com/recipe',
        'ingredients': [
          {'name': 'soy sauce', 'measure': '3/4 cup'},
          {'name': 'chicken breasts', 'measure': '2'},
        ],
        'is_saved': true,
        'bookmark_id': 7,
      });

      expect(detail.tags, ['Meat', 'Casserole']);
      expect(detail.ingredients.length, 2);
      expect(detail.ingredients.first.name, 'soy sauce');
      expect(detail.ingredients.first.measure, '3/4 cup');
      expect(detail.isSaved, isTrue);
      expect(detail.bookmarkId, 7);

      final cleared = detail.copyWith(isSaved: false, clearBookmarkId: true);
      expect(cleared.isSaved, isFalse);
      expect(cleared.bookmarkId, isNull);
      expect(cleared.name, detail.name);
    });
  });

  group('SavedRecipe', () {
    test('parses JSON, serializes toJson, and updates note with copyWith', () {
      final saved = SavedRecipe.fromJson({
        'id': 12,
        'meal_id': '52772',
        'name': 'Teriyaki Chicken Casserole',
        'thumbnail':
            'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
        'category': 'Chicken',
        'area': 'Japanese',
        'note': 'Kurangi kecap asin.',
        'created_at': '2026-11-30T08:00:00Z',
        'updated_at': '2026-11-30T09:00:00Z',
      });

      expect(saved.id, 12);
      expect(saved.subtitle, 'Chicken • Japanese');
      expect(saved.note, 'Kurangi kecap asin.');
      expect(saved.createdAt, isNotNull);

      final serialized = saved.toJson();
      expect(serialized['meal_id'], '52772');
      expect(serialized['note'], 'Kurangi kecap asin.');

      final updated = saved.copyWith(note: 'Ganti ayam dengan tahu.');
      expect(updated.note, 'Ganti ayam dengan tahu.');
      expect(updated.id, 12);
    });
  });
}
