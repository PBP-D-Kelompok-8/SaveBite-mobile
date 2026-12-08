import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_form.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';
import 'package:savebite_mobile/resep_komunitas/utils/recipe_actions.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipe});

  final CommunityRecipe recipe;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late Future<CommunityRecipe> _future;

  @override
  void initState() {
    super.initState();
    // Future dibuat di initState (bukan di build) agar request tidak
    // terkirim ulang setiap widget dibangun ulang.
    _future = _loadLatest();
  }

  Future<CommunityRecipe> _loadLatest() {
    final id = widget.recipe.id;
    if (id == null) return Future<CommunityRecipe>.value(widget.recipe);
    return context.read<CommunityRecipeProvider>().service.fetchRecipe(id);
  }

  void _reload() {
    setState(() {
      _future = _loadLatest();
    });
  }

  Future<void> _edit(CommunityRecipe recipe) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ResepKomunitasForm(recipe: recipe)),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _delete(CommunityRecipe recipe) async {
    final deleted = await confirmAndDeleteRecipe(context, recipe);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SaveBiteSessionClient>();

    return FutureBuilder<CommunityRecipe>(
      future: _future,
      initialData: widget.recipe,
      builder: (context, snapshot) {
        final recipe = snapshot.data ?? widget.recipe;
        final isOwner = isRecipeOwner(session, recipe);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              recipe.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              if (isOwner) ...[
                IconButton(
                  key: const Key('detail_edit_button'),
                  tooltip: 'Edit resep',
                  icon: const Icon(Icons.edit),
                  onPressed: () => _edit(recipe),
                ),
                IconButton(
                  key: const Key('detail_delete_button'),
                  tooltip: 'Hapus resep',
                  icon: const Icon(Icons.delete),
                  onPressed: () => _delete(recipe),
                ),
              ],
            ],
          ),
          body: _buildBody(recipe, snapshot.error),
        );
      },
    );
  }

  Widget _buildBody(CommunityRecipe recipe, Object? error) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (error != null) _buildErrorBanner(error),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildImage(recipe),
              ),
              const SizedBox(height: 16),
              Text(
                recipe.title,
                key: const Key('detail_title'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.account_circle_rounded, size: 16),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      recipe.author,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
              if (recipe.lastEdited != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Terakhir diubah: ${_formatDate(recipe.lastEdited!)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              _sectionTitle('Deskripsi'),
              Text(recipe.description, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bahan Utama: ',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Expanded(
                    child: Text(
                      recipe.mainIngred,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _sectionTitle('Alat & Bahan'),
              for (final line in recipe.ingredientLines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(fontSize: 16)),
                      Expanded(
                        child: Text(line, style: const TextStyle(fontSize: 16)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              _sectionTitle('Panduan'),
              Text(recipe.steps, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildErrorBanner(Object error) {
    final message = error is CommunityRecipeException
        ? error.message
        : 'Gagal memuat versi terbaru resep ini.';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SaveBiteColors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: SaveBiteColors.onErrorContainer),
            ),
          ),
          TextButton(onPressed: _reload, child: const Text('Muat Ulang')),
        ],
      ),
    );
  }

  Widget _buildImage(CommunityRecipe recipe) {
    if (recipe.imageUrl.isEmpty) return _buildImagePlaceholder();
    return Image.network(
      recipe.imageUrl,
      width: double.infinity,
      height: 220,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _buildImagePlaceholder(),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 220,
      color: const Color(0xFFB71C1C),
      child: const Center(
        child: Icon(Icons.restaurant, color: Colors.white, size: 35),
      ),
    );
  }

  String _formatDate(DateTime value) {
    final d = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}
