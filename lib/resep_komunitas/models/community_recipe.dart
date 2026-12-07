/// Model resep komunitas yang disinkronkan dengan `CommunityRecipeSerializer`
/// di Django (`/api/v3/recipes/`).
class CommunityRecipe {
  const CommunityRecipe({
    this.id,
    this.author = '',
    required this.title,
    required this.mainIngred,
    this.imageUrl = '',
    required this.description,
    required this.ingredients,
    required this.steps,
    this.lastEdited,
  });

  final int? id;
  final String author;
  final String title;
  final String mainIngred;
  final String imageUrl;
  final String description;
  final String ingredients;
  final String steps;
  final DateTime? lastEdited;

  /// Mengubah JSON snake_case dari DRF menjadi objek Dart.
  factory CommunityRecipe.fromJson(Map<String, dynamic> json) {
    return CommunityRecipe(
      id: _asInt(json['id']),
      author: _asString(json['author']),
      title: _asString(json['title']),
      mainIngred: _asString(json['main_ingred']),
      imageUrl: _asString(json['image_url']),
      description: _asString(json['description']),
      ingredients: _asString(json['ingredients']),
      steps: _asString(json['steps']),
      lastEdited: _asDate(json['last_edited']),
    );
  }

  /// Hanya field yang boleh ditulis klien. `id`, `author`, dan `last_edited`
  /// read-only di serializer Django sehingga tidak ikut dikirim.
  Map<String, dynamic> toJson() => {
        'title': title,
        'main_ingred': mainIngred,
        'image_url': imageUrl,
        'description': description,
        'ingredients': ingredients,
        'steps': steps,
      };

  /// Bahan-bahan dipecah per baris (satu bahan per baris di Django).
  List<String> get ingredientLines => ingredients
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
}

String _asString(Object? value) => value?.toString() ?? '';

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? _asDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;