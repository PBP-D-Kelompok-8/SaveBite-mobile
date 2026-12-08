/// Menggabungkan kategori dan asal masakan untuk subjudul kartu resep.
String buildRecipeSubtitle(String category, String area) {
  final parts = <String>[];
  if (category.isNotEmpty) {
    parts.add(category);
  }
  if (area.isNotEmpty) {
    parts.add(area);
  }
  return parts.join(' • ');
}

/// Ringkasan resep hasil pencarian dari endpoint `/api/v1/katalog/recipes/`.
class RecipeSummary {
  final String mealId;
  final String name;
  final String thumbnail;
  final String category;
  final String area;
  final int? matches;

  const RecipeSummary({
    required this.mealId,
    required this.name,
    this.thumbnail = '',
    this.category = '',
    this.area = '',
    this.matches,
  });

  factory RecipeSummary.fromJson(Map<String, dynamic> json) {
    return RecipeSummary(
      mealId: (json['meal_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      thumbnail: (json['thumbnail'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      area: (json['area'] ?? '').toString(),
      matches: (json['matches'] as num?)?.toInt(),
    );
  }

  /// Gabungan kategori dan asal masakan untuk ditampilkan di bawah judul.
  String get subtitle => buildRecipeSubtitle(category, area);
}

/// Satu bahan beserta takaran pada detail resep.
class RecipeIngredient {
  final String name;
  final String measure;

  const RecipeIngredient({required this.name, this.measure = ''});

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      name: (json['name'] ?? '').toString(),
      measure: (json['measure'] ?? '').toString(),
    );
  }
}

/// Detail lengkap resep dari endpoint `/api/v1/katalog/recipes/<meal_id>/`.
class RecipeDetail {
  final String mealId;
  final String name;
  final String thumbnail;
  final String category;
  final String area;
  final String instructions;
  final List<String> tags;
  final String youtube;
  final String source;
  final List<RecipeIngredient> ingredients;
  final bool isSaved;
  final int? bookmarkId;

  const RecipeDetail({
    required this.mealId,
    required this.name,
    this.thumbnail = '',
    this.category = '',
    this.area = '',
    this.instructions = '',
    this.tags = const [],
    this.youtube = '',
    this.source = '',
    this.ingredients = const [],
    this.isSaved = false,
    this.bookmarkId,
  });

  factory RecipeDetail.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final tags = <String>[];
    if (rawTags is List) {
      for (final tag in rawTags) {
        if (tag == null) continue;
        final text = tag.toString().trim();
        if (text.isNotEmpty) {
          tags.add(text);
        }
      }
    }

    final rawIngredients = json['ingredients'];
    final ingredients = <RecipeIngredient>[];
    if (rawIngredients is List) {
      for (final item in rawIngredients) {
        if (item is Map<String, dynamic>) {
          ingredients.add(RecipeIngredient.fromJson(item));
        }
      }
    }

    return RecipeDetail(
      mealId: (json['meal_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      thumbnail: (json['thumbnail'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      area: (json['area'] ?? '').toString(),
      instructions: (json['instructions'] ?? '').toString(),
      tags: tags,
      youtube: (json['youtube'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      ingredients: ingredients,
      isSaved: json['is_saved'] == true,
      bookmarkId: (json['bookmark_id'] as num?)?.toInt(),
    );
  }

  /// Gabungan kategori dan asal masakan untuk ditampilkan di bawah judul.
  String get subtitle => buildRecipeSubtitle(category, area);

  /// Membuat salinan dengan status bookmark yang diperbarui.
  RecipeDetail copyWith({
    bool? isSaved,
    int? bookmarkId,
    bool clearBookmarkId = false,
  }) {
    return RecipeDetail(
      mealId: mealId,
      name: name,
      thumbnail: thumbnail,
      category: category,
      area: area,
      instructions: instructions,
      tags: tags,
      youtube: youtube,
      source: source,
      ingredients: ingredients,
      isSaved: isSaved ?? this.isSaved,
      bookmarkId: clearBookmarkId ? null : (bookmarkId ?? this.bookmarkId),
    );
  }
}
