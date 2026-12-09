import 'package:flutter/material.dart';
import 'package:savebite_mobile/katalog/models/recipe.dart';
import 'package:savebite_mobile/katalog/models/saved_recipe.dart';

/// Menampilkan foto resep dari URL atau placeholder sederhana jika kosong/gagal.
class RecipeThumbnail extends StatelessWidget {
  final String url;
  final double height;
  final double borderRadius;

  const RecipeThumbnail({
    super.key,
    required this.url,
    this.height = 160,
    this.borderRadius = 12,
  });

  Widget _buildPlaceholder(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        Icons.restaurant_rounded,
        size: 48,
        color: colorScheme.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = url.trim();
    final uri = Uri.tryParse(trimmedUrl);
    final isValidHttpUrl =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    if (!isValidHttpUrl) {
      return _buildPlaceholder(context);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        trimmedUrl,
        width: double.infinity,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildPlaceholder(context),
      ),
    );
  }
}

/// Kartu ringkasan resep pada hasil pencarian katalog.
class RecipeCard extends StatelessWidget {
  final RecipeSummary recipe;
  final VoidCallback onViewDetail;
  final VoidCallback? onSave;
  final bool isSaving;

  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onViewDetail,
    this.onSave,
    this.isSaving = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onViewDetail,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecipeThumbnail(url: recipe.thumbnail),
              const SizedBox(height: 12),
              Text(
                recipe.name,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (recipe.subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  recipe.subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (recipe.matches != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Cocok dengan ${recipe.matches} bahan',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: onViewDetail,
                      child: const Text('Lihat resep'),
                    ),
                  ),
                  if (onSave != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isSaving ? null : onSave,
                        child: isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Simpan'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu resep yang sudah disimpan beserta catatan pribadi pengguna.
class SavedRecipeCard extends StatelessWidget {
  final SavedRecipe recipe;
  final VoidCallback onViewDetail;
  final VoidCallback onEditNote;
  final VoidCallback onDelete;
  final bool isDeleting;

  const SavedRecipeCard({
    super.key,
    required this.recipe,
    required this.onViewDetail,
    required this.onEditNote,
    required this.onDelete,
    this.isDeleting = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final hasNote = recipe.note.trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RecipeThumbnail(url: recipe.thumbnail),
            const SizedBox(height: 12),
            Text(
              recipe.name,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (recipe.subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                recipe.subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Catatan pribadi',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasNote ? recipe.note : 'Belum ada catatan pribadi.',
                    style: textTheme.bodyMedium?.copyWith(
                      fontStyle: hasNote ? FontStyle.normal : FontStyle.italic,
                      color: hasNote
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: isDeleting ? null : onViewDetail,
                    child: const Text('Lihat resep'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: isDeleting ? null : onEditNote,
                    child: const Text('Edit catatan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isDeleting ? null : onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  side: BorderSide(color: colorScheme.error),
                ),
                icon: isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Hapus dari daftar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
