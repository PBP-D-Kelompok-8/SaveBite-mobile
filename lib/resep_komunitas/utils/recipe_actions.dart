import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';

/// `true` bila pengguna yang login adalah penulis resep. `author` dari API
/// berupa username, jadi dibandingkan dengan username sesi. Server tetap
/// memvalidasi kepemilikan; ini hanya untuk menampilkan/menyembunyikan tombol.
bool isRecipeOwner(SaveBiteSessionClient session, CommunityRecipe recipe) {
  final username = session.currentUsername;
  return session.isAuthenticated &&
      username != null &&
      username.isNotEmpty &&
      recipe.author == username;
}

/// Route guard: membuka [LoginPage] bila belum login. Mengembalikan `true`
/// jika pada akhirnya pengguna sudah terautentikasi.
Future<bool> ensureLoggedIn(BuildContext context) async {
  final session = context.read<SaveBiteSessionClient>();
  if (session.isAuthenticated) return true;
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const LoginPage()),
  );
  return session.isAuthenticated;
}

/// Dialog konfirmasi lalu menghapus resep lewat API. `true` bila terhapus.
Future<bool> confirmAndDeleteRecipe(
  BuildContext context,
  CommunityRecipe recipe,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus resep?'),
      content: Text('Resep "${recipe.title}" akan dihapus permanen.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  final provider = context.read<CommunityRecipeProvider>();
  final messenger = ScaffoldMessenger.of(context);
  try {
    await provider.deleteRecipe(recipe);
    messenger.showSnackBar(
      const SnackBar(content: Text('Resep berhasil dihapus.')),
    );
    return true;
  } on CommunityRecipeException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return false;
  }
}