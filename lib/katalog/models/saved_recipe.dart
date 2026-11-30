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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'meal_id': mealId,
      'name': name,
      'thumbnail': thumbnail,
      'category': category,
      'area': area,
      'note': note,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  /// Gabungan kategori dan asal masakan untuk ditampilkan di bawah judul.
  String get subtitle {
    final parts = <String>[];
    if (category.isNotEmpty) {
      parts.add(category);
    }
    if (area.isNotEmpty) {
      parts.add(area);
    }
    return parts.join(' • ');
  }

  /// Membuat salinan dengan catatan atau waktu pembaruan terbaru.
  SavedRecipe copyWith({String? note, DateTime? updatedAt}) {
    return SavedRecipe(
      id: id,
      mealId: mealId,
      name: name,
      thumbnail: thumbnail,
      category: category,
      area: area,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
