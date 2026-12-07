import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/providers/community_recipe_provider.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';

/// Form tambah resep. Bila [recipe] diisi, form berubah menjadi mode edit.
class ResepKomunitasForm extends StatefulWidget {
  const ResepKomunitasForm({super.key, this.recipe});

  final CommunityRecipe? recipe;

  @override
  State<ResepKomunitasForm> createState() => _ResepKomunitasFormState();
}

class _ResepKomunitasFormState extends State<ResepKomunitasForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _imageUrl;
  late final TextEditingController _title;
  late final TextEditingController _mainIngred;
  late final TextEditingController _description;
  late final TextEditingController _ingredients;
  late final TextEditingController _steps;

  Map<String, String> _serverErrors = {};
  bool _isSubmitting = false;

  bool get _isEditing => widget.recipe != null;

  @override
  void initState() {
    super.initState();
    final r = widget.recipe;
    _imageUrl = TextEditingController(text: r?.imageUrl ?? '');
    _title = TextEditingController(text: r?.title ?? '');
    _mainIngred = TextEditingController(text: r?.mainIngred ?? '');
    _description = TextEditingController(text: r?.description ?? '');
    _ingredients = TextEditingController(text: r?.ingredients ?? '');
    _steps = TextEditingController(text: r?.steps ?? '');
  }

  @override
  void dispose() {
    _imageUrl.dispose();
    _title.dispose();
    _mainIngred.dispose();
    _description.dispose();
    _ingredients.dispose();
    _steps.dispose();
    super.dispose();
  }

  // ---------- Validasi (disamakan dengan serializer Django) ----------

  String? _validateRequired(String? value, String emptyMessage, {int? max}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return emptyMessage;
    if (max != null && text.length > max) return 'Maksimal $max karakter.';
    return null;
  }

  String? _validateImageUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null; // opsional
    if (text.length > 500) return 'Maksimal 500 karakter.';
    final uri = Uri.tryParse(text);
    final valid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    return valid
        ? null
        : 'Masukkan URL gambar yang valid (diawali http:// atau https://).';
  }

  void _clearServerError(String key) {
    if (!_serverErrors.containsKey(key)) return;
    setState(() {
      _serverErrors = Map<String, String>.from(_serverErrors)..remove(key);
    });
  }

  // ---------- Submit: pemanggilan asinkron ke web service ----------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _serverErrors = {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<CommunityRecipeProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final original = widget.recipe;
    final draft = CommunityRecipe(
      id: original?.id,
      author: original?.author ?? '',
      title: _title.text.trim(),
      mainIngred: _mainIngred.text.trim(),
      imageUrl: _imageUrl.text.trim(),
      description: _description.text.trim(),
      ingredients: _ingredients.text.trim(),
      steps: _steps.text.trim(),
    );

    setState(() {
      _isSubmitting = true;
    });
    try {
      if (_isEditing) {
        await provider.updateRecipe(draft);
      } else {
        await provider.createRecipe(draft);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Resep berhasil diperbarui.'
                : 'Resep berhasil dibagikan!',
          ),
        ),
      );
      navigator.pop(true);
    } on CommunityRecipeException catch (e) {
      if (e.isUnauthorized) {
        // Token kedaluwarsa: sesi sudah dihapus oleh SaveBiteSessionClient.
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
        navigator.pop(false);
        return;
      }
      if (!mounted) return;
      setState(() {
        _serverErrors = e.fieldErrors;
      });
      if (e.fieldErrors.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // ---------- UI ----------

  Widget _buildField({
    required Key fieldKey,
    required String serverKey,
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        key: fieldKey,
        controller: controller,
        enabled: !_isSubmitting,
        minLines: maxLines,
        maxLines: maxLines,
        keyboardType: keyboardType ??
            (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: maxLines > 1,
          errorText: _serverErrors[serverKey],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
        validator: validator,
        onChanged: (_) => _clearServerError(serverKey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Resep' : 'Bagikan Resep'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildField(
                      fieldKey: const Key('form_image_url_field'),
                      serverKey: 'image_url',
                      controller: _imageUrl,
                      label: 'URL Foto Resep (opsional)',
                      hint: 'https://contoh.com/foto.jpg',
                      keyboardType: TextInputType.url,
                      validator: _validateImageUrl,
                    ),
                    _buildField(
                      fieldKey: const Key('form_title_field'),
                      serverKey: 'title',
                      controller: _title,
                      label: 'Judul Resep',
                      hint: 'Nasi Goreng Sayur',
                      validator: (v) => _validateRequired(
                        v,
                        'Judul resep tidak boleh kosong.',
                        max: 200,
                      ),
                    ),
                    _buildField(
                      fieldKey: const Key('form_main_ingred_field'),
                      serverKey: 'main_ingred',
                      controller: _mainIngred,
                      label: 'Bahan Utama',
                      hint: 'Nasi putih',
                      validator: (v) => _validateRequired(
                        v,
                        'Bahan utama tidak boleh kosong.',
                        max: 200,
                      ),
                    ),
                    _buildField(
                      fieldKey: const Key('form_description_field'),
                      serverKey: 'description',
                      controller: _description,
                      label: 'Deskripsi',
                      hint: 'Nasi goreng dengan sayur segar.',
                      maxLines: 3,
                      validator: (v) => _validateRequired(
                        v,
                        'Deskripsi tidak boleh kosong.',
                      ),
                    ),
                    _buildField(
                      fieldKey: const Key('form_ingredients_field'),
                      serverKey: 'ingredients',
                      controller: _ingredients,
                      label: 'Bahan-bahan (satu per baris)',
                      hint: '2 buah mentimun\n1 buah wortel\nGaram secukupnya',
                      maxLines: 5,
                      validator: (v) => _validateRequired(
                        v,
                        'Bahan-bahan tidak boleh kosong.',
                      ),
                    ),
                    _buildField(
                      fieldKey: const Key('form_steps_field'),
                      serverKey: 'steps',
                      controller: _steps,
                      label: 'Langkah Memasak',
                      hint: '1. Siapkan alat dan bahan.\n2. Cincang bahan.',
                      maxLines: 6,
                      validator: (v) => _validateRequired(
                        v,
                        'Langkah memasak tidak boleh kosong.',
                      ),
                    ),
                    FilledButton(
                      key: const Key('form_submit_button'),
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _isEditing ? 'Simpan Perubahan' : 'Simpan Resep',
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}