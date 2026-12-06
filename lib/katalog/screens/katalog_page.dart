import 'package:flutter/material.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/katalog/models/recipe.dart';
import 'package:savebite_mobile/katalog/screens/recipe_detail_page.dart';
import 'package:savebite_mobile/katalog/screens/saved_recipes_page.dart';
import 'package:savebite_mobile/katalog/services/katalog_api_service.dart';
import 'package:savebite_mobile/katalog/widgets/katalog_auth_helper.dart';
import 'package:savebite_mobile/katalog/widgets/recipe_card.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';

/// Halaman utama Modul 1: pencarian resep bahan sisa dan akses daftar bookmark.
class KatalogPage extends StatefulWidget {
  final KatalogApiService? apiService;
  final SaveBiteSessionClient? sessionClient;

  const KatalogPage({super.key, this.apiService, this.sessionClient});

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  final _formKey = GlobalKey<FormState>();
  final _queryController = TextEditingController();
  final _ingredientsController = TextEditingController();

  SaveBiteSessionClient? _ownedSessionClient;
  late final SaveBiteSessionClient _sessionClient;
  late final KatalogApiService _apiService;

  List<RecipeSummary> _recipes = [];
  bool _hasSearched = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _savingMealId;

  @override
  void initState() {
    super.initState();
    _sessionClient = _resolveSessionClient();
    _apiService =
        widget.apiService ?? KatalogApiService(sessionClient: _sessionClient);
    _sessionClient.addListener(_onSessionChanged);
  }

  SaveBiteSessionClient _resolveSessionClient() {
    if (widget.sessionClient != null) {
      return widget.sessionClient!;
    }
    if (widget.apiService != null) {
      return widget.apiService!.sessionClient;
    }
    final globalSession = findGlobalSessionClient(context);
    if (globalSession != null) {
      return globalSession;
    }
    _ownedSessionClient = SaveBiteSessionClient();
    return _ownedSessionClient!;
  }

  @override
  void dispose() {
    _sessionClient.removeListener(_onSessionChanged);
    _ownedSessionClient?.dispose();
    _queryController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  String? _validateQuery(String? value) {
    if (value != null && value.trim().length > 100) {
      return 'Nama resep maksimal 100 karakter.';
    }
    return null;
  }

  String? _validateIngredients(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    if (value.trim().length > 200) {
      return 'Daftar bahan maksimal 200 karakter.';
    }

    final uniqueIngredients = <String>[];
    for (final part in value.split(',')) {
      final cleaned = part.trim().toLowerCase();
      if (cleaned.isNotEmpty && !uniqueIngredients.contains(cleaned)) {
        uniqueIngredients.add(cleaned);
      }
    }

    if (uniqueIngredients.length > 3) {
      return 'Masukkan maksimal 3 bahan sekaligus.';
    }
    return null;
  }

  Future<void> _runSearch() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final query = _queryController.text.trim();
    final ingredients = _ingredientsController.text.trim();

    if (query.isEmpty && ingredients.isEmpty) {
      setState(() {
        _hasSearched = true;
        _recipes = [];
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _hasSearched = true;
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final recipes = await _apiService.searchRecipes(
        query: query,
        ingredients: ingredients,
      );
      if (!mounted) return;
      setState(() {
        _recipes = recipes;
        _isLoading = false;
      });
    } on KatalogApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal mengambil daftar resep.';
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshSearch() async {
    if (!_hasSearched) {
      return;
    }
    await _runSearch();
  }

  void _resetSearch() {
    _queryController.clear();
    _ingredientsController.clear();
    _formKey.currentState?.reset();
    setState(() {
      _recipes = [];
      _hasSearched = false;
      _errorMessage = null;
    });
  }

  void _applyQuickIngredient(String ingredient) {
    _queryController.clear();
    _ingredientsController.text = ingredient;
    _runSearch();
  }

  void _applyQuickQuery(String query) {
    _ingredientsController.clear();
    _queryController.text = query;
    _runSearch();
  }

  Future<void> _openSavedRecipes() async {
    if (!_sessionClient.isAuthenticated) {
      final loggedIn = await openGlobalLoginPage(context, _sessionClient);
      if (!mounted || !loggedIn) return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SavedRecipesPage(
          apiService: _apiService,
          sessionClient: _sessionClient,
        ),
      ),
    );
  }

  Future<void> _handleAuthAction() async {
    if (_sessionClient.isAuthenticated) {
      await _sessionClient.logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kamu telah keluar dari akun.')),
      );
      return;
    }

    await openGlobalLoginPage(context, _sessionClient);
  }

  Future<void> _saveRecipe(RecipeSummary recipe) async {
    if (!_sessionClient.isAuthenticated) {
      final loggedIn = await openGlobalLoginPage(context, _sessionClient);
      if (!mounted || !loggedIn) return;
    }

    setState(() {
      _savingMealId = recipe.mealId;
    });

    try {
      await _apiService.saveBookmark(recipe.mealId);
      if (!mounted) return;
      setState(() {
        _savingMealId = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Resep "${recipe.name}" disimpan ke daftar.')),
        );
    } on KatalogApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _savingMealId = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error.isUnauthorized
                  ? 'Sesi login berakhir. Silakan masuk kembali.'
                  : error.message,
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _savingMealId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan resep. Coba lagi.')),
      );
    }
  }

  void _openDetail(RecipeSummary recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeDetailPage(
          mealId: recipe.mealId,
          initialName: recipe.name,
          apiService: _apiService,
          sessionClient: _sessionClient,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Resep Bahan Sisa'),
        actions: [
          IconButton(
            tooltip: 'Resep Tersimpan',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: _openSavedRecipes,
          ),
          IconButton(
            tooltip: _sessionClient.isAuthenticated ? 'Keluar' : 'Masuk',
            icon: Icon(
              _sessionClient.isAuthenticated
                  ? Icons.logout_rounded
                  : Icons.login_rounded,
            ),
            onPressed: _handleAuthAction,
          ),
        ],
      ),
      drawer: const LeftDrawer(),
      body: RefreshIndicator(
        onRefresh: _refreshSearch,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildSearchPanel(context),
            const SizedBox(height: 20),
            _buildResultsSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SAVE FOOD, COOK SMART',
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Katalog Resep Bahan Sisa',
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          'Temukan inspirasi dari bahan yang masih kamu punya. Cari berdasarkan nama resep, bahan sisa, atau kombinasi keduanya.',
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        if (_sessionClient.isAuthenticated) ...[
          const SizedBox(height: 10),
          Chip(
            avatar: Icon(
              Icons.person_outline_rounded,
              size: 18,
              color: colorScheme.primary,
            ),
            label: Text(
              (_sessionClient.currentUsername ?? '').isNotEmpty
                  ? 'Masuk sebagai ${_sessionClient.currentUsername}'
                  : 'Sudah masuk',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSearchPanel(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _queryController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama resep',
                  hintText: 'Contoh: pasta, soup, curry',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                validator: _validateQuery,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ingredientsController,
                textInputAction: TextInputAction.search,
                onFieldSubmitted: (_) => _runSearch(),
                decoration: const InputDecoration(
                  labelText: 'Bahan sisa',
                  hintText: 'Contoh: ayam, nasi, telur',
                  helperText: 'Maksimal 3 bahan, pisahkan dengan koma (bahasa Indonesia didukung).',
                  helperMaxLines: 2,
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.kitchen_outlined),
                ),
                validator: _validateIngredients,
              ),
              const SizedBox(height: 12),
              Text('Pencarian cepat:', style: textTheme.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ActionChip(
                    label: const Text('Ayam'),
                    onPressed: _isLoading
                        ? null
                        : () => _applyQuickIngredient('ayam'),
                  ),
                  ActionChip(
                    label: const Text('Telur'),
                    onPressed: _isLoading
                        ? null
                        : () => _applyQuickIngredient('telur'),
                  ),
                  ActionChip(
                    label: const Text('Nasi'),
                    onPressed: _isLoading
                        ? null
                        : () => _applyQuickIngredient('nasi'),
                  ),
                  ActionChip(
                    label: const Text('Pasta'),
                    onPressed: _isLoading
                        ? null
                        : () => _applyQuickQuery('pasta'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _isLoading ? null : _runSearch,
                      child: const Text('Cari resep'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: _isLoading ? null : _resetSearch,
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultsSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: colorScheme.error,
              ),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _runSearch,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasSearched) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.restaurant_menu_rounded,
                size: 48,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'Siap mengolah bahan sisa?',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Masukkan nama resep atau hingga 3 bahan sisa di atas, lalu tekan Cari resep.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_recipes.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 48,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                'Resep tidak ditemukan',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Coba ubah kata kunci atau gunakan maksimal 3 bahan sisa yang lebih umum.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hasil pencarian',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          '${_recipes.length} resep ditemukan.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        ..._recipes.map(
          (recipe) => RecipeCard(
            recipe: recipe,
            isSaving: _savingMealId == recipe.mealId,
            onViewDetail: () => _openDetail(recipe),
            onSave: () => _saveRecipe(recipe),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Data resep disediakan oleh TheMealDB.',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
