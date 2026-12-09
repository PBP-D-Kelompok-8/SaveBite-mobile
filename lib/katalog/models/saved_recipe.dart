import 'package:savebite_mobile/katalog/models/recipe.dart';

/// Resep yang disimpan (bookmark) beserta catatan pribadi pengguna.
class SavedRecipe {
  final int id;
  final String mealId;
  final String name;
  final String thumbnail;
  final String category;
  final String area;
  final String note;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SavedRecipe({
    required this.id,
    required this.mealId,
    required this.name,
    this.thumbnail = '',
    this.category = '',
    this.area = '',
    this.note = '',
    this.createdAt,
    this.updatedAt,
  });

  factory SavedRecipe.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return SavedRecipe(
      id: (json['id'] as num).toInt(),
      mealId: (json['meal_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      thumbnail: (json['thumbnail'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      area: (json['area'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }

  /// Gabungan kategori dan asal masakan untuk ditampilkan di bawah judul.
  String get subtitle => buildRecipeSubtitle(category, area);
}
