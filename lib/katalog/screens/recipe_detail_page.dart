import 'package:flutter/material.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/katalog/models/recipe.dart';
import 'package:savebite_mobile/katalog/services/katalog_api_service.dart';
import 'package:savebite_mobile/katalog/widgets/katalog_auth_helper.dart';
import 'package:savebite_mobile/katalog/widgets/recipe_card.dart';

/// Halaman detail resep lengkap dengan bahan, cara memasak, dan tombol bookmark.
class RecipeDetailPage extends StatefulWidget {
  final String mealId;
  final String? initialName;
  final KatalogApiService? apiService;
  final SaveBiteSessionClient? sessionClient;

  const RecipeDetailPage({
    super.key,
    required this.mealId,
    this.initialName,
    this.apiService,
    this.sessionClient,
  });

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  SaveBiteSessionClient? _ownedSessionClient;
  late final SaveBiteSessionClient _sessionClient;
  late final KatalogApiService _apiService;

  RecipeDetail? _detail;
  bool _isLoading = true;
  bool _isUpdatingBookmark = false;
  bool _wasAuthenticated = false;
  bool _isLoginForSave = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _sessionClient = _resolveSessionClient();
    _wasAuthenticated = _sessionClient.isAuthenticated;
    _apiService =
        widget.apiService ?? KatalogApiService(sessionClient: _sessionClient);
    _sessionClient.addListener(_onSessionChanged);
    _loadDetail();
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
    super.dispose();
  }

  void _onSessionChanged() {
    if (!mounted) return;
    final isAuthenticated = _sessionClient.isAuthenticated;
    if (_wasAuthenticated && !isAuthenticated) {
      _wasAuthenticated = false;
      setState(() {
        _detail = _detail?.copyWith(isSaved: false, clearBookmarkId: true);
      });
      return;
    }
    if (!_wasAuthenticated && isAuthenticated) {
      _wasAuthenticated = true;
      setState(() {});
      if (!_isLoginForSave && !_isLoading && !_isUpdatingBookmark) {
        _loadDetail();
      }
      return;
    }
    setState(() {});
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final detail = await _apiService.getRecipeDetail(widget.mealId);
      if (!mounted) return;
      final resolvedDetail = _sessionClient.isAuthenticated
          ? detail
          : detail.copyWith(isSaved: false, clearBookmarkId: true);
      setState(() {
        _detail = resolvedDetail;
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
        _errorMessage = 'Gagal memuat detail resep.';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveRecipe(RecipeDetail detail) async {
    if (_isUpdatingBookmark) {
      return;
    }

    if (!_sessionClient.isAuthenticated) {
      _isLoginForSave = true;
      final bool loggedIn;
      try {
        loggedIn = await openGlobalLoginPage(context, _sessionClient);
      } finally {
        _isLoginForSave = false;
      }
      if (!mounted || !loggedIn) return;
    }

    setState(() {
      _isUpdatingBookmark = true;
    });

    try {
      final saved = await _apiService.saveBookmark(detail.mealId);
      if (!mounted) return;
      if (!_sessionClient.isAuthenticated) {
        setState(() {
          _isUpdatingBookmark = false;
        });
        return;
      }
      setState(() {
        _detail = (_detail ?? detail).copyWith(
          isSaved: true,
          bookmarkId: saved.id,
        );
        _isUpdatingBookmark = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Resep disimpan ke daftar bookmark.')),
        );
    } on KatalogApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isUpdatingBookmark = false;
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
        _isUpdatingBookmark = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan resep. Coba lagi.')),
        );
    }
  }

  Future<void> _removeBookmark(RecipeDetail detail) async {
    if (_isUpdatingBookmark) {
      return;
    }

    final bookmarkId = detail.bookmarkId;
    if (bookmarkId == null || !_sessionClient.isAuthenticated) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus dari daftar?'),
        content: Text(
          'Hapus "${detail.name}" dari daftar resep tersimpan kamu?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || !_sessionClient.isAuthenticated) {
      return;
    }

    setState(() {
      _isUpdatingBookmark = true;
    });

    try {
      await _apiService.deleteBookmark(bookmarkId);
      if (!mounted) return;
      setState(() {
        _detail = (_detail ?? detail).copyWith(
          isSaved: false,
          clearBookmarkId: true,
        );
        _isUpdatingBookmark = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Resep dihapus dari daftar bookmark.')),
        );
    } on KatalogApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isUpdatingBookmark = false;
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
        _isUpdatingBookmark = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Gagal menghapus bookmark. Coba lagi.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialName = widget.initialName?.trim();
    final titleText =
        _detail?.name ??
        (initialName != null && initialName.isNotEmpty
            ? initialName
            : 'Detail Resep');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titleText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadDetail,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (_isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 160),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }

    if (_errorMessage != null || _detail == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Icon(Icons.error_outline_rounded, size: 52, color: colorScheme.error),
          const SizedBox(height: 12),
          Text(
            _errorMessage ?? 'Detail resep tidak tersedia.',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: _loadDetail,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }

    final detail = _detail!;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        RecipeThumbnail(url: detail.thumbnail, height: 220),
        const SizedBox(height: 16),
        if (detail.subtitle.isNotEmpty) ...[
          Text(
            detail.subtitle.toUpperCase(),
            style: textTheme.labelMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          detail.name,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        if (detail.tags.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: detail.tags.map((tag) => Chip(label: Text(tag))).toList(),
          ),
        ],
        const SizedBox(height: 14),
        _buildBookmarkSection(context, detail),
        const SizedBox(height: 22),
        Text(
          'Bahan',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (detail.ingredients.isEmpty)
          const Text('Daftar bahan tidak tersedia.')
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                children: detail.ingredients.map((ingredient) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  '),
                        Expanded(
                          child: Text(
                            ingredient.name,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (ingredient.measure.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              ingredient.measure,
                              textAlign: TextAlign.end,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        const SizedBox(height: 22),
        Text(
          'Cara memasak',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          detail.instructions.isNotEmpty
              ? detail.instructions
              : 'Instruksi memasak tidak tersedia.',
          style: textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
        if (detail.source.isNotEmpty || detail.youtube.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(
            'Sumber & Referensi',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          if (detail.source.isNotEmpty) ...[
            Text('Sumber resep:', style: textTheme.labelMedium),
            SelectableText(detail.source),
            const SizedBox(height: 8),
          ],
          if (detail.youtube.isNotEmpty) ...[
            Text('Video tutorial:', style: textTheme.labelMedium),
            SelectableText(detail.youtube),
          ],
        ],
        const SizedBox(height: 24),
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

  Widget _buildBookmarkSection(BuildContext context, RecipeDetail detail) {
    final colorScheme = Theme.of(context).colorScheme;

    if (!detail.isSaved) {
      return Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: _isUpdatingBookmark ? null : () => _saveRecipe(detail),
          icon: _isUpdatingBookmark
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.bookmark_add_outlined),
          label: const Text('Simpan resep'),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Chip(
          avatar: Icon(
            Icons.bookmark_added_rounded,
            size: 18,
            color: colorScheme.primary,
          ),
          label: const Text('Tersimpan'),
        ),
        if (detail.bookmarkId != null)
          OutlinedButton.icon(
            onPressed: _isUpdatingBookmark
                ? null
                : () => _removeBookmark(detail),
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.error,
              side: BorderSide(color: colorScheme.error),
            ),
            icon: _isUpdatingBookmark
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Hapus dari daftar'),
          ),
      ],
    );
  }
}
