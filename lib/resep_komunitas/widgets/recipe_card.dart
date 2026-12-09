import 'package:flutter/material.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.isOwner,
    required this.onDetail,
    this.onEdit,
    this.onDelete,
  });

  final CommunityRecipe recipe;

  /// Edit dan hapus hanya muncul untuk penulis resep.
  final bool isOwner;
  final VoidCallback onDetail;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: SaveBiteColors.inkLight,
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: recipe.imageUrl.isNotEmpty
                ? Image.network(
                    recipe.imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildImagePlaceholder(),
                  )
                : _buildImagePlaceholder(),
          ),
          Expanded(
            flex: 7,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: SaveBiteColors.inkDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.account_circle_rounded, size: 12),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          recipe.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Text('|', style: TextStyle(fontSize: 12)),
                      ),
                      const Icon(Icons.local_grocery_store_rounded, size: 12),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          recipe.mainIngred,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Expanded(
                    child: Text(
                      recipe.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color.fromARGB(175, 54, 47, 34),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 30,
                          child: ElevatedButton.icon(
                            key: Key('recipe_detail_${recipe.id}'),
                            onPressed: onDetail,
                            icon: const Icon(Icons.menu_book, size: 13),
                            label: const Text(
                              'Detail',
                              style: TextStyle(fontSize: 11),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SaveBiteColors.accentDarkGreen,
                              foregroundColor: SaveBiteColors.inkLight,
                              padding: EdgeInsets.zero,
                              elevation: 0,
                            ),
                          ),
                        ),
                      ),
                      if (isOwner) ...[
                        const SizedBox(width: 5),
                        _buildActionButton(
                          key: Key('recipe_edit_${recipe.id}'),
                          icon: Icons.edit,
                          onPressed: onEdit,
                        ),
                        const SizedBox(width: 4),
                        _buildActionButton(
                          key: Key('recipe_delete_${recipe.id}'),
                          icon: Icons.delete,
                          onPressed: onDelete,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      color: SaveBiteColors.accentGreen,
      child: const Center(
        child: Icon(Icons.restaurant, color: Colors.white, size: 35),
      ),
    );
  }

  Widget _buildActionButton({
    required Key key,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 30,
      height: 27,
      child: IconButton(
        key: key,
        onPressed: onPressed,
        icon: Icon(icon, size: 14),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: SaveBiteColors.accentBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }
}
