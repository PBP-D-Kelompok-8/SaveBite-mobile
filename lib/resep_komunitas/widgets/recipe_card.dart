
import 'package:flutter/material.dart';
import '../model/communityRecipe.dart';

class RecipeCard extends StatelessWidget {
  final CommunityRecipe recipe;

  // Authentication information
  final bool isLoggedIn;
  final int? currentUserId;

  // Button callbacks
  final VoidCallback onDetail;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const RecipeCard({
    super.key,
    required this.recipe,
    required this.isLoggedIn,
    required this.currentUserId,
    required this.onDetail,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Check whether the logged-in user owns this recipe.
    final bool isOwner =
        isLoggedIn &&
        currentUserId != null;
        // && recipe.author == currentUserId;

    return Card(
      color: const Color(0xFFF5F5BD),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recipe image
          Expanded(
            flex: 5,
            child: recipe.imageUrl.isNotEmpty
                ? Image.network(
                    recipe.imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildImagePlaceholder();
                    },
                  )
                : _buildImagePlaceholder(),
          ),

          // Recipe information
          Expanded(
            flex: 7,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Recipe title
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF263B1D),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Main ingredient and author
                  Row(
                    spacing: 4,
                    children: [
                      Icon(Icons.account_circle_rounded, size: 12,),
                      Text(recipe.author, style: TextStyle(fontSize: 12),),
                      Text("|"),
                      Icon(Icons.local_grocery_store_rounded, size: 12,),
                      Text(recipe.mainIngred, style: TextStyle(fontSize: 12),),
                    ],
                  ),
                  
                  const SizedBox(height: 2),

                  // Recipe description
                  Expanded(
                    child: Text(
                      recipe.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Action buttons
                  Row(
                    children: [
                      // Detail button is available to everyone.
                      Expanded(
                        child: SizedBox(
                          height: 30,
                          child: ElevatedButton.icon(
                            onPressed: onDetail,
                            icon: const Icon(
                              Icons.menu_book,
                              size: 13,
                            ),
                            label: const Text(
                              'Lihat Detail',
                              style: TextStyle(fontSize: 10),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color(0xFF263B1D),
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.zero,
                              elevation: 0,
                            ),
                          ),
                        ),
                      ),

                      // Edit and Delete are only visible to the owner.
                      if (isOwner) ...[
                        const SizedBox(width: 5),

                        _buildActionButton(
                          icon: Icons.edit,
                          onPressed: onEdit,
                        ),

                        const SizedBox(width: 4),

                        _buildActionButton(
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

  // Placeholder when recipe has no image.
  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFB71C1C),
      child: const Center(
        child: Icon(
          Icons.restaurant,
          color: Colors.white,
          size: 35,
        ),
      ),
    );
  }

  // Reusable button for Edit and Delete.
  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 30,
      height: 27,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 14),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xFF527B86),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    );
  }
}
