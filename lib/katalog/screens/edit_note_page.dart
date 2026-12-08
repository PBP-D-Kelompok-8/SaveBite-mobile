import 'package:flutter/material.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/katalog/models/saved_recipe.dart';
import 'package:savebite_mobile/katalog/services/katalog_api_service.dart';
import 'package:savebite_mobile/katalog/widgets/katalog_auth_helper.dart';

/// Halaman untuk mengubah catatan pribadi pada resep yang sudah disimpan.
class EditNotePage extends StatefulWidget {
  final SavedRecipe recipe;
  final KatalogApiService? apiService;
  final SaveBiteSessionClient? sessionClient;

  const EditNotePage({
    super.key,
    required this.recipe,
    this.apiService,
    this.sessionClient,
  });

  @override
  State<EditNotePage> createState() => _EditNotePageState();
}

class _EditNotePageState extends State<EditNotePage> {
  final _formKey = GlobalKey<FormState>();
  SaveBiteSessionClient? _ownedSessionClient;
  late final SaveBiteSessionClient _sessionClient;
  late final TextEditingController _noteController;
  late final KatalogApiService _apiService;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.recipe.note);
    _sessionClient = _resolveSessionClient();
    _apiService =
        widget.apiService ?? KatalogApiService(sessionClient: _sessionClient);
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
    _ownedSessionClient?.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    if (_isSaving) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_sessionClient.isAuthenticated) {
      final loggedIn = await openGlobalLoginPage(context, _sessionClient);
      if (!mounted || !loggedIn) return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final updated = await _apiService.updateBookmarkNote(
        bookmarkId: widget.recipe.id,
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, _sessionClient.isAuthenticated ? updated : null);
    } on KatalogApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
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
        _isSaving = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal menyimpan catatan. Coba lagi nanti.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit Catatan Resep',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'CATATAN PRIBADI',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.recipe.name,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (widget.recipe.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      widget.recipe.subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _noteController,
                    enabled: !_isSaving,
                    maxLines: 5,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Catatan pribadi',
                      hintText:
                          'Contoh: kurangi garam atau ganti ayam dengan tahu.',
                      helperText: 'Maksimal 500 karakter. Catatan ini hanya untuk akunmu.',
                      helperMaxLines: 2,
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value != null && value.trim().length > 500) {
                        return 'Catatan maksimal 500 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _isSaving ? null : _saveNote,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan perubahan'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    child: const Text('Kembali'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
