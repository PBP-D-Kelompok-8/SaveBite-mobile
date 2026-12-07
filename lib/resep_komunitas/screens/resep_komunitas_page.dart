import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_detail.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_form.dart';
import 'package:savebite_mobile/resep_komunitas/utils/recipe_actions.dart';
import 'package:savebite_mobile/resep_komunitas/widgets/recipe_card.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';

class ResepKomunitasPage extends StatefulWidget {
  const ResepKomunitasPage({super.key});

  @override
  State<ResepKomunitasPage> createState() => _ResepKomunitasPageState();
}

class _ResepKomunitasPageState extends State<ResepKomunitasPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final provider = context.read<CommunityRecipeProvider>();
    _searchController.text = provider.query;
    // Fetch dijalankan setelah frame pertama supaya notifyListeners()
    // tidak terpanggil saat widget tree sedang dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.loadRecipes();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        context.read<CommunityRecipeProvider>().loadRecipes(query: value);
      }
    });
    setState(() {}); // memperbarui ikon clear
  }

  void _onSearchSubmitted(String value) {
    _debounce?.cancel();
    context.read<CommunityRecipeProvider>().loadRecipes(query: value);
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<CommunityRecipeProvider>().loadRecipes(query: '');
    setState(() {});
  }

  Future<void> _selectFilter({required bool mine}) async {
    final provider = context.read<CommunityRecipeProvider>();
    if (mine && !await ensureLoggedIn(context)) return;
    if (!mounted) return;
    provider.setMineOnly(mine);
  }

  Future<void> _openForm({CommunityRecipe? recipe}) async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ResepKomunitasForm(recipe: recipe)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CommunityRecipeProvider>();
    final session = context.watch<SaveBiteSessionClient>();
    final recipes = provider.visibleRecipes(session.currentUsername);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resep Komunitas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      drawer: const LeftDrawer(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                _buildSearchBar(),
                _buildFilterChips(provider),
                if (provider.status == CommunityRecipeStatus.error &&
                    provider.recipes.isNotEmpty)
                  _buildErrorBanner(provider.errorMessage),
                Expanded(child: _buildContent(provider, recipes, session)),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('resep_add_fab'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add, color: SaveBiteColors.inkLight,),
        label: const Text('Bagikan Resep', style: TextStyle(color: SaveBiteColors.inkLight),),
        backgroundColor: SaveBiteColors.accentDarkGreen,

      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jelajahi Resep',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28),
          ),
          SizedBox(height: 2),
          Text(
            'Ubah bahan yang tersisa jadi hidangan istimewa.',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TextField(
        key: const Key('resep_search_field'),
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
        onSubmitted: _onSearchSubmitted,
        decoration: SaveBiteTheme.inputDecoration(
          hintText: 'Cari judul / bahan utama',
          suffixIcon: _searchController.text.isEmpty
              ? const Icon(Icons.search)
              : IconButton(
                  key: const Key('resep_search_clear'),
                  icon: const Icon(Icons.close),
                  onPressed: _clearSearch,
                ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(CommunityRecipeProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            key: const Key('filter_all'),
            label: const Text('Semua Resep'),
            selected: !provider.mineOnly,
            onSelected: (_) => _selectFilter(mine: false),
          ),
          ChoiceChip(
            key: const Key('filter_mine'),
            label: const Text('Resep Saya'),
            selected: provider.mineOnly,
            onSelected: (_) => _selectFilter(mine: true),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String? message) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SaveBiteColors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message ?? 'Gagal memperbarui daftar resep.',
        style: const TextStyle(color: SaveBiteColors.onErrorContainer),
      ),
    );
  }

  Widget _buildContent(
    CommunityRecipeProvider provider,
    List<CommunityRecipe> recipes,
    SaveBiteSessionClient session,
  ) {
    if (provider.status == CommunityRecipeStatus.loading &&
        provider.recipes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.status == CommunityRecipeStatus.error &&
        provider.recipes.isEmpty) {
      return _MessageView(
        icon: Icons.cloud_off_rounded,
        message: provider.errorMessage ?? 'Gagal memuat resep.',
        actionLabel: 'Coba Lagi',
        onAction: () => provider.loadRecipes(),
      );
    }

    if (recipes.isEmpty) {
      final emptyMessage = provider.mineOnly
          ? 'Kamu belum membagikan resep apa pun.'
          : provider.query.isNotEmpty
              ? 'Tidak ada resep yang cocok dengan "${provider.query}".'
              : 'Belum ada resep komunitas. Jadilah yang pertama berbagi!';
      return RefreshIndicator(
        onRefresh: () => provider.loadRecipes(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            _MessageView(
              icon: Icons.menu_book_rounded,
              message: emptyMessage,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadRecipes(),
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.62,
        ),
        itemCount: recipes.length,
        itemBuilder: (context, index) {
          final recipe = recipes[index];
          return RecipeCard(
            key: ValueKey('recipe_card_${recipe.id}'),
            recipe: recipe,
            isOwner: isRecipeOwner(session, recipe),
            onDetail: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RecipeDetailScreen(recipe: recipe),
              ),
            ),
            onEdit: () => _openForm(recipe: recipe),
            onDelete: () => confirmAndDeleteRecipe(context, recipe),
          );
        },
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}