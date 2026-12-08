import 'package:flutter/foundation.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';

enum CommunityRecipeStatus { initial, loading, success, error }

/// State daftar resep komunitas: hasil fetch, pencarian, filter "Resep Saya",
/// dan operasi tambah/ubah/hapus.
class CommunityRecipeProvider extends ChangeNotifier {
  CommunityRecipeProvider({required this.service});

  final CommunityRecipeService service;

  CommunityRecipeStatus _status = CommunityRecipeStatus.initial;
  List<CommunityRecipe> _recipes = const [];
  String _query = '';
  bool _mineOnly = false;
  String? _errorMessage;
  int _generation = 0;
  bool _disposed = false;

  CommunityRecipeStatus get status => _status;
  List<CommunityRecipe> get recipes => List.unmodifiable(_recipes);
  String get query => _query;
  bool get mineOnly => _mineOnly;
  String? get errorMessage => _errorMessage;

  /// Daftar yang ditampilkan, sudah memperhitungkan filter "Resep Saya".
  List<CommunityRecipe> visibleRecipes(String? username) {
    if (!_mineOnly) return recipes;
    if (username == null || username.isEmpty) return const [];
    return _recipes.where((r) => r.author == username).toList();
  }

  void setMineOnly(bool value) {
    if (_mineOnly == value) return;
    _mineOnly = value;
    _safeNotify();
  }

  /// Mengambil daftar resep dari server. Jika [query] diberikan, pencarian
  /// diganti. Hasil request yang sudah usang (ada request lebih baru) diabaikan.
  Future<void> loadRecipes({String? query}) async {
    if (query != null) _query = query.trim();
    final generation = ++_generation;
    _status = CommunityRecipeStatus.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await service.fetchRecipes(query: _query);
      if (generation != _generation) return;
      _recipes = result;
      _status = CommunityRecipeStatus.success;
    } on CommunityRecipeException catch (e) {
      if (generation != _generation) return;
      _status = CommunityRecipeStatus.error;
      _errorMessage = e.message;
    } catch (_) {
      if (generation != _generation) return;
      _status = CommunityRecipeStatus.error;
      _errorMessage = 'Terjadi kesalahan tak terduga. Coba lagi.';
    }
    _safeNotify();
  }

  Future<CommunityRecipe> createRecipe(CommunityRecipe draft) async {
    final created = await service.createRecipe(draft);
    _recipes = [created, ..._recipes];
    _safeNotify();
    return created;
  }

  Future<CommunityRecipe> updateRecipe(CommunityRecipe recipe) async {
    final updated = await service.updateRecipe(recipe);
    _recipes = [updated, ..._recipes.where((r) => r.id != updated.id)];
    _safeNotify();
    return updated;
  }

  Future<void> deleteRecipe(CommunityRecipe recipe) async {
    final id = recipe.id;
    if (id == null) return;
    await service.deleteRecipe(id);
    _recipes = _recipes.where((r) => r.id != id).toList();
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
