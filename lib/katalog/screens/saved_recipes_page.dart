import 'package:flutter/material.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/katalog/models/saved_recipe.dart';
import 'package:savebite_mobile/katalog/screens/edit_note_page.dart';
import 'package:savebite_mobile/katalog/screens/recipe_detail_page.dart';
import 'package:savebite_mobile/katalog/services/katalog_api_service.dart';
import 'package:savebite_mobile/katalog/widgets/katalog_auth_helper.dart';
import 'package:savebite_mobile/katalog/widgets/recipe_card.dart';

/// Halaman daftar resep tersimpan (bookmark) beserta catatan pribadi pengguna.
class SavedRecipesPage extends StatefulWidget {
  final KatalogApiService? apiService;
  final SaveBiteSessionClient? sessionClient;

  const SavedRecipesPage({super.key, this.apiService, this.sessionClient});

  @override
  State<SavedRecipesPage> createState() => _SavedRecipesPageState();
}

class _SavedRecipesPageState extends State<SavedRecipesPage> {
  SaveBiteSessionClient? _ownedSessionClient;
  late final SaveBiteSessionClient _sessionClient;
  late final KatalogApiService _apiService;

  List<SavedRecipe> _bookmarks = [];
  bool _isLoading = false;
  bool _wasAuthenticated = false;
  bool _hasAttemptedLoad = false;
  String? _errorMessage;
  int? _deletingId;

  @override
  void initState() {
    super.initState();
    _sessionClient = _resolveSessionClient();
    _wasAuthenticated = _sessionClient.isAuthenticated;
    _apiService =
        widget.apiService ?? KatalogApiService(sessionClient: _sessionClient);
    _sessionClient.addListener(_onSessionChanged);
    if (_sessionClient.isAuthenticated) {
      _loadBookmarks();
    }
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
      _hasAttemptedLoad = false;
      setState(() {
        _bookmarks = [];
        _isLoading = false;
        _errorMessage = null;
        _deletingId = null;
      });
      return;
    }
    if (!_wasAuthenticated && isAuthenticated) {
      _wasAuthenticated = true;
      setState(() {});
      if (!_isLoading) {
        _loadBookmarks();
      }
      return;
    }
    setState(() {});
  }

  Future<void> _loadBookmarks() async {
    if (!_sessionClient.isAuthenticated) {
      return;
    }

    _hasAttemptedLoad = true;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final bookmarks = await _apiService.getBookmarks();
      if (!mounted || !_sessionClient.isAuthenticated) {
        return;
      }
      setState(() {
        _bookmarks = bookmarks;
        _isLoading = false;
      });
    } on KatalogApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.isUnauthorized || !_sessionClient.isAuthenticated
            ? null
            : error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || !_sessionClient.isAuthenticated) {
        return;
      }
      setState(() {
        _errorMessage = 'Gagal memuat resep tersimpan.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openLogin() async {
    if (_sessionClient.isAuthenticated) {
      return;
    }

    final loggedIn = await openGlobalLoginPage(context, _sessionClient);
    if (loggedIn && mounted && !_hasAttemptedLoad) {
      await _loadBookmarks();
    }
  }

  Future<void> _openDetail(SavedRecipe item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeDetailPage(
          mealId: item.mealId,
          initialName: item.name,
          apiService: _apiService,
          sessionClient: _sessionClient,
        ),
      ),
    );
    if (mounted && _sessionClient.isAuthenticated) {
      await _loadBookmarks();
    }
  }

  Future<void> _openEditNote(SavedRecipe item) async {
    final updated = await Navigator.push<SavedRecipe>(
      context,
      MaterialPageRoute(
        builder: (_) => EditNotePage(
          recipe: item,
          apiService: _apiService,
          sessionClient: _sessionClient,
        ),
      ),
    );

    if (updated != null && mounted && _sessionClient.isAuthenticated) {
      final index = _bookmarks.indexWhere((b) => b.id == updated.id);
      if (index != -1) {
        setState(() {
          _bookmarks[index] = updated;
        });
      } else {
        await _loadBookmarks();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Catatan resep diperbarui.')),
        );
    }
  }

  Future<void> _deleteBookmark(SavedRecipe item) async {
    if (_deletingId != null || !_sessionClient.isAuthenticated) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus dari daftar?'),
        content: Text('Hapus "${item.name}" dari daftar resep tersimpan kamu?'),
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
      _deletingId = item.id;
    });

    try {
      await _apiService.deleteBookmark(item.id);
      if (!mounted) return;
      setState(() {
        _bookmarks.removeWhere((b) => b.id == item.id);
        _deletingId = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Resep dihapus dari daftar bookmark.')),
        );
    } on KatalogApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _deletingId = null;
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
        _deletingId = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Gagal menghapus resep. Coba lagi.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resep Tersimpan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: !_sessionClient.isAuthenticated
          ? _buildLoginPrompt(context)
          : RefreshIndicator(
              onRefresh: _loadBookmarks,
              child: _buildBookmarkList(context),
            ),
    );
  }

  Widget _buildLoginPrompt(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 56,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Login diperlukan',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masuk ke akun SaveBite untuk melihat dan mengelola resep tersimpan kamu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _openLogin,
              icon: const Icon(Icons.login_rounded),
              label: const Text('Masuk'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarkList(BuildContext context) {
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

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Icon(Icons.error_outline_rounded, size: 52, color: colorScheme.error),
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: _loadBookmarks,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'KOLEKSI PRIBADI',
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Resep Tersimpan',
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Daftar resep yang kamu simpan beserta catatan pribadi.',
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${_bookmarks.length} resep tersimpan',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.search_rounded, size: 18),
              label: const Text('Cari resep lagi'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_bookmarks.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.bookmark_border_rounded,
                    size: 48,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada resep tersimpan.',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Simpan resep favorit dari Katalog untuk melihatnya di sini.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ..._bookmarks.map(
            (item) => SavedRecipeCard(
              recipe: item,
              isDeleting: _deletingId == item.id,
              onViewDetail: () => _openDetail(item),
              onEditNote: () => _openEditNote(item),
              onDelete: () => _deleteBookmark(item),
            ),
          ),
        const SizedBox(height: 16),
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
