import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

CommunityRecipe sampleRecipe({
  int? id = 1,
  String author = 'alice',
  String title = 'Nasi Goreng Sisa',
  String mainIngred = 'Nasi',
}) {
  return CommunityRecipe(
    id: id,
    author: author,
    title: title,
    mainIngred: mainIngred,
    description: 'Nasi semalam diolah lagi.',
    ingredients: 'Nasi\nTelur\nKecap',
    steps: '1. Tumis bumbu\n2. Masukkan nasi',
  );
}

/// Pengganti service asli: "server" di memori, tanpa jaringan.
class FakeRecipeService extends CommunityRecipeService {
  FakeRecipeService({List<CommunityRecipe> seed = const []})
      : _store = List<CommunityRecipe>.of(seed),
        super(
          sessionClient: SaveBiteSessionClient(baseUrl: 'https://example.test'),
        );

  final List<CommunityRecipe> _store;
  bool failLoad = false;
  CommunityRecipeException? failSaveWith;
  int fetchCount = 0;
  int _nextId = 100;

  List<CommunityRecipe> get stored => List.unmodifiable(_store);

  @override
  Future<List<CommunityRecipe>> fetchRecipes({String? query}) async {
    fetchCount++;
    if (failLoad) {
      throw const CommunityRecipeException(
        'Gagal memuat resep.',
        statusCode: 500,
      );
    }
    final q = (query ?? '').trim().toLowerCase();
    return _store
        .where(
          (r) =>
              q.isEmpty ||
              r.title.toLowerCase().contains(q) ||
              r.mainIngred.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Future<CommunityRecipe> fetchRecipe(int id) async {
    return _store.firstWhere(
      (r) => r.id == id,
      orElse: () => throw const CommunityRecipeException(
        'Resep tidak ditemukan.',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<CommunityRecipe> createRecipe(CommunityRecipe recipe) async {
    final error = failSaveWith;
    if (error != null) throw error;
    final created = CommunityRecipe(
      id: _nextId++,
      author: 'alice',
      title: recipe.title,
      mainIngred: recipe.mainIngred,
      imageUrl: recipe.imageUrl,
      description: recipe.description,
      ingredients: recipe.ingredients,
      steps: recipe.steps,
    );
    _store.insert(0, created);
    return created;
  }

  @override
  Future<CommunityRecipe> updateRecipe(CommunityRecipe recipe) async {
    final error = failSaveWith;
    if (error != null) throw error;
    final index = _store.indexWhere((r) => r.id == recipe.id);
    if (index == -1) {
      throw const CommunityRecipeException(
        'Resep tidak ditemukan.',
        statusCode: 404,
      );
    }
    final updated = CommunityRecipe(
      id: recipe.id,
      author: _store[index].author,
      title: recipe.title,
      mainIngred: recipe.mainIngred,
      imageUrl: recipe.imageUrl,
      description: recipe.description,
      ingredients: recipe.ingredients,
      steps: recipe.steps,
    );
    _store[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteRecipe(int id) async {
    _store.removeWhere((r) => r.id == id);
  }
}

Widget buildTestApp({
  required SaveBiteSessionClient session,
  required CommunityRecipeProvider provider,
  required Widget home,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SaveBiteSessionClient>.value(value: session),
      ChangeNotifierProvider<CommunityRecipeProvider>.value(value: provider),
    ],
    child: MaterialApp(theme: SaveBiteTheme.build(), home: home),
  );
}

/// Layar tinggi supaya seluruh form/grid terlihat dan bisa di-tap.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}