import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/jurnal_makanan/models/food_log.dart';
import 'package:savebite_mobile/jurnal_makanan/services/food_log_service.dart';
import 'package:savebite_mobile/request_board/services/session_client.dart';

/// Form tambah/edit log. Kalau [log] diisi berarti mode edit.
/// Mengembalikan `true` lewat Navigator.pop kalau berhasil disimpan.
class FoodLogFormPage extends StatefulWidget {
  final FoodLog? log;
  const FoodLogFormPage({super.key, this.log});

  @override
  State<FoodLogFormPage> createState() => _FoodLogFormPageState();
}

class _FoodLogFormPageState extends State<FoodLogFormPage> {
  static const _units = {
    'kg': 'Kilogram',
    'gr': 'Gram',
    'pcs': 'Pieces',
    'porsi': 'Porsi',
    'liter': 'Liter',
  };
  static const _statuses = {
    'terselamatkan': 'Terselamatkan',
    'terbuang': 'Terbuang',
  };

  final _formKey = GlobalKey<FormState>();
  late final FoodLogService _service;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _notesCtrl;
  late String _unit;
  late String _status;

  bool _saving = false;
  String? _error;
  Map<String, String> _fieldErrors = {};

  bool get _isEdit => widget.log != null;

  @override
  void initState() {
    super.initState();
    _service = FoodLogService(context.read<SaveBiteSessionClient>());
    final l = widget.log;
    _nameCtrl = TextEditingController(text: l?.foodName ?? '');
    _qtyCtrl = TextEditingController(text: l != null ? '${l.quantity}' : '');
    _notesCtrl = TextEditingController(text: l?.notes ?? '');
    _unit = _units.containsKey(l?.unit) ? l!.unit : 'pcs';
    _status = _statuses.containsKey(l?.status) ? l!.status : 'terselamatkan';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
      _fieldErrors = {};
    });

    try {
      final qty = int.parse(_qtyCtrl.text.trim());
      if (_isEdit) {
        await _service.updateLog(widget.log!.id, {
          'food_name': _nameCtrl.text.trim(),
          'quantity': qty,
          'unit': _unit,
          'status': _status,
          'notes': _notesCtrl.text.trim(),
        });
      } else {
        await _service.createLog(
          foodName: _nameCtrl.text.trim(),
          quantity: qty,
          unit: _unit,
          status: _status,
          notes: _notesCtrl.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on FoodLogException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _fieldErrors = e.fieldErrors;
        _saving = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Terjadi kesalahan: $e';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(_isEdit ? 'Edit Catatan' : 'Tambah Catatan'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameCtrl,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                onChanged: (_) =>
                    setState(() => _fieldErrors.remove('food_name')),
                decoration: InputDecoration(
                  labelText: 'Nama makanan',
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['food_name'],
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama makanan wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _qtyCtrl,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      onChanged: (_) =>
                          setState(() => _fieldErrors.remove('quantity')),
                      decoration: InputDecoration(
                        labelText: 'Jumlah',
                        border: const OutlineInputBorder(),
                        errorText: _fieldErrors['quantity'],
                      ),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 1) return 'Minimal 1';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _unit,
                      decoration: const InputDecoration(
                        labelText: 'Satuan',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final e in _units.entries)
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ],
                      onChanged: _saving
                          ? null
                          : (v) {
                              if (v != null) setState(() => _unit = v);
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final e in _statuses.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: _saving
                    ? null
                    : (v) {
                        if (v != null) setState(() => _status = v);
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesCtrl,
                enabled: !_saving,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
