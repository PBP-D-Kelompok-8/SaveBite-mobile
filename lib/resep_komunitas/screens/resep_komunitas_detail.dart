import 'package:flutter/material.dart';
import 'package:savebite_mobile/resep_komunitas/model/communityRecipe.dart';

class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key, required this.recipe});

  final CommunityRecipe recipe;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(recipe.title, style: TextStyle(fontWeight: FontWeight.bold),)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            recipe.imageUrl.isNotEmpty
              ? Image.network(
                  recipe.imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildImageThumbnailPlaceholder();
                  },
                )
              : _buildImageThumbnailPlaceholder(),

            const SizedBox(height: 16),
            
            Text(
              recipe.title,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 2),
            Row(
              spacing: 4,
              children: [
                Icon(Icons.account_circle_rounded, size: 16,),
                Text(recipe.author, style: TextStyle(fontSize: 16),),
              ],
            ),
            
            const SizedBox(height: 12),
            Text('Deskripsi', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),),
            Text(recipe.description, style: TextStyle(fontSize: 16),),
            
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Bahan Utama: ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(recipe.description, style: TextStyle(fontSize: 16),),
              ]
            ),
            
            const SizedBox(height: 8),
            Text('Alat & Bahan', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),),
            Text(recipe.ingredients, style: TextStyle(fontSize: 16),),

            const SizedBox(height: 8),
            Text('Panduan', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),),
            Text(recipe.steps, style: TextStyle(fontSize: 16),),

            
          ],
        ),
      ),
    );
  }

  Widget _buildImageThumbnailPlaceholder() {
    return Container(
      width: double.infinity,
      height: 220,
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
}
