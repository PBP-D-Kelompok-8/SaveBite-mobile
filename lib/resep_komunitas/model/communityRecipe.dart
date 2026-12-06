//import 'package:jsonannotation/jsonannotation.dart';


/// Portfolio project synchronized with the Django REST Framework API.
// @JsonSerializable(fieldRename: FieldRename.snake)

class CommunityRecipe {
  final int? id;
  final String author;

  final String title;
  final String mainIngred;
  final String imageUrl;
  final String description;
  final String ingredients;
  final String steps;
  final DateTime? lastEdited;

  const CommunityRecipe({
    this.id,
    required this.author,
    required this.title,
    required this.mainIngred,
    required this.imageUrl,
    required this.description,
    required this.ingredients,
    required this.steps,
    this.lastEdited,
  });
}
