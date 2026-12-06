import 'package:flutter/material.dart';
import 'package:savebite_mobile/resep_komunitas/model/communityRecipe.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_detail.dart';
import 'package:savebite_mobile/resep_komunitas/widgets/recipe_card.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';
import 'package:savebite_mobile/resep_komunitas/screens/resep_komunitas_form.dart';

class ResepKomunitasPage extends StatelessWidget {
  const ResepKomunitasPage({super.key});

  static const List<CommunityRecipe> _items = [
    CommunityRecipe(author: "author", title: "Bakwan Jagung", mainIngred: "Jagung", 
                    imageUrl: "https://www.dapurkobe.co.id/wp-content/uploads/bakwan-jagung-manado.jpg", 
                    description: "Jagung pipil yang tersisa menjadi lauk untuk dibagikan.", 
                    ingredients: "ingredients", 
                    steps: "steps"),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resep Komunitas', style: TextStyle(fontWeight: FontWeight.bold),),
      ),

      drawer: const LeftDrawer(),

      body: SafeArea(
        // Center + ConstrainedBox: batasi lebar agar rapi di layar lebar
        // (Chrome/desktop), tanpa mengubah tampilan di HP.
        
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            // SingleCvhildScrollView: halaman bisa di-scroll sehingga tidak
            // overflow pada layar kecil.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Jelajahi Resep',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 32,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Ubah bahan yang tersisa jadi hidangan istimewa.',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                          
                  const SizedBox(height: 16),
                  // Kisi 3 kolom berisi tombol aksi.
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,

                    // shrinkWrap: tinggi kisi mengikuti isinya.
                    shrinkWrap: true,
                    // Scroll ditangani SingleChildScrollView di atasnya.
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final item in _items)
                        RecipeCard(
                          recipe: item,
                          isLoggedIn: false,
                          currentUserId: 0,

                          onDetail: () {
                            // Navigate to recipe detail
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: item)),
                            );
                          },

                          onEdit: () {
                            // Navigate to edit form
                            return;
                          },

                          onDelete: () {
                            // Delete recipe
                            return;
                          },
                        )
                    ],
                  ),
                ],
              ),
            ),
          ),
        
      ),
    
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ResepKomunitasForm(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
