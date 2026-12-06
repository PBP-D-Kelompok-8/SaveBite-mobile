import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:savebite_mobile/auth/session_client.dart';

import '../models/food_rescue_plan.dart';
import '../services/food_rescue_plan_service.dart';
import '../widgets/food_rescue_plan_card.dart';

class FoodRescuePlanPage extends StatefulWidget {
  const FoodRescuePlanPage({super.key});

  @override
  State<FoodRescuePlanPage> createState() =>
      _FoodRescuePlanPageState();
}

class _FoodRescuePlanPageState
    extends State<FoodRescuePlanPage> {
  late final FoodRescuePlanService _service;

  final List<FoodRescuePlan> _plans = [];

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _service = FoodRescuePlanService(
      context.read<SaveBiteSessionClient>(),
    );

    _loadPlans();
  }

  // READ: Mengambil rescue plans dari Django API.
  Future<void> _loadPlans() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final plans = await _service.fetchPlans();

      if (!mounted) return;

      setState(() {
        _plans
          ..clear()
          ..addAll(plans);

        _isLoading = false;
      });
    } on FoodRescuePlanException catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Gagal memuat rescue plans.';
        _isLoading = false;
      });
    }
  }

  // CREATE dan UPDATE: Menampilkan form rescue plan.
  Future<void> _showPlanForm({
    FoodRescuePlan? plan,
  }) async {
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(
      text: plan?.namaBahan ?? '',
    );

    final quantityController = TextEditingController(
      text: plan?.jumlah.toString() ?? '1',
    );

    final notesController = TextEditingController(
      text: plan?.notes ?? '',
    );

    String selectedUnit = plan?.satuan ?? 'pcs';
    String selectedAction = plan?.metodeAksi ?? 'cook';

    DateTime selectedDate =
        plan?.targetDate ?? DateTime.now();

    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                plan == null ? 'Create Plan' : 'Edit Plan',
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Food Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Food name is required';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 12),

                      TextFormField(
                        controller: quantityController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quantity',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final quantity =
                              int.tryParse(value ?? '');

                          if (quantity == null ||
                              quantity <= 0) {
                            return 'Enter a valid quantity';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        initialValue: selectedUnit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'kg',
                            child: Text('Kilogram'),
                          ),
                          DropdownMenuItem(
                            value: 'gr',
                            child: Text('Gram'),
                          ),
                          DropdownMenuItem(
                            value: 'pcs',
                            child: Text('Pieces'),
                          ),
                          DropdownMenuItem(
                            value: 'porsi',
                            child: Text('Porsi'),
                          ),
                          DropdownMenuItem(
                            value: 'liter',
                            child: Text('Liter'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    selectedUnit = value;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        initialValue: selectedAction,
                        decoration: const InputDecoration(
                          labelText: 'Action Method',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'cook',
                            child: Text('Cook'),
                          ),
                          DropdownMenuItem(
                            value: 'preserve',
                            child: Text('Preserve'),
                          ),
                          DropdownMenuItem(
                            value: 'share',
                            child: Text('Share'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    selectedAction = value;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 12),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Target Date'),
                        subtitle: Text(
                          '${selectedDate.day}/'
                          '${selectedDate.month}/'
                          '${selectedDate.year}',
                        ),
                        trailing: const Icon(
                          Icons.calendar_month,
                        ),
                        onTap: isSaving
                            ? null
                            : () async {
                                final date =
                                    await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );

                                if (date != null) {
                                  setDialogState(() {
                                    selectedDate = date;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 8),

                      TextFormField(
                        controller: notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Notes (Optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                FilledButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!
                              .validate()) {
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            final namaBahan =
                                nameController.text.trim();

                            final jumlah = int.parse(
                              quantityController.text,
                            );

                            final notes =
                                notesController.text.trim();

                            late final FoodRescuePlan savedPlan;

                            if (plan == null) {
                              // CREATE: POST API.
                              savedPlan =
                                  await _service.createPlan(
                                namaBahan: namaBahan,
                                jumlah: jumlah,
                                satuan: selectedUnit,
                                targetDate: selectedDate,
                                metodeAksi: selectedAction,
                                notes: notes,
                              );
                            } else {
                              // UPDATE: PATCH API.
                              savedPlan =
                                  await _service.updatePlan(
                                plan.id,
                                {
                                  'nama_bahan': namaBahan,
                                  'jumlah': jumlah,
                                  'satuan': selectedUnit,
                                  'target_date': _formatDate(
                                    selectedDate,
                                  ),
                                  'metode_aksi': selectedAction,
                                  'notes': notes,
                                },
                              );
                            }

                            if (!mounted) return;

                            setState(() {
                              if (plan == null) {
                                _plans.insert(0, savedPlan);
                              } else {
                                final index =
                                    _plans.indexWhere(
                                  (item) =>
                                      item.id == savedPlan.id,
                                );

                                if (index != -1) {
                                  _plans[index] = savedPlan;
                                }
                              }
                            });

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }

                            _showMessage(
                              plan == null
                                  ? 'Rescue plan created successfully.'
                                  : 'Rescue plan updated successfully.',
                            );
                          } on FoodRescuePlanException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                isSaving = false;
                              });
                            }

                            _showMessage(e.message);
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                isSaving = false;
                              });
                            }

                            _showMessage(
                              'Failed to save rescue plan.',
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    quantityController.dispose();
    notesController.dispose();
  }

  // DELETE: Menghapus rescue plan dari Django API.
  Future<void> _deletePlan(FoodRescuePlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Plan?'),
        content: Text(
          'Are you sure you want to delete ${plan.namaBahan}?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deletePlan(plan.id);

      if (!mounted) return;

      setState(() {
        _plans.removeWhere(
          (item) => item.id == plan.id,
        );
      });

      _showMessage('Rescue plan deleted successfully.');
    } on FoodRescuePlanException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Failed to delete rescue plan.');
    }
  }

  // UPDATE STATUS: Mengubah status melalui PATCH API.
  Future<void> _updateStatus(FoodRescuePlan plan) async {
    final selectedStatus =
        await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Mark as Success'),
              leading: const Icon(
                Icons.check_circle,
                color: Colors.green,
              ),
              onTap: () {
                Navigator.pop(context, 'success');
              },
            ),
            ListTile(
              title: const Text('Mark as Failed'),
              leading: const Icon(
                Icons.cancel,
                color: Colors.red,
              ),
              onTap: () {
                Navigator.pop(context, 'failed');
              },
            ),
          ],
        ),
      ),
    );

    if (selectedStatus == null) return;

    try {
      final updatedPlan = await _service.updatePlan(
        plan.id,
        {
          'status': selectedStatus,
        },
      );

      if (!mounted) return;

      setState(() {
        final index = _plans.indexWhere(
          (item) => item.id == updatedPlan.id,
        );

        if (index != -1) {
          _plans[index] = updatedPlan;
        }
      });

      _showMessage('Rescue plan status updated.');
    } on FoodRescuePlanException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Failed to update rescue plan status.');
    }
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Food Rescue Planner',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 56,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _loadPlans,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : _plans.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.eco_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No rescue plans yet.',
                            style: TextStyle(fontSize: 16),
                          ),
                          Text('Create your first plan!'),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadPlans,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Text(
                            'Manage Your Food',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            'Plan how to use your ingredients '
                            'and reduce food waste.',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),

                          const SizedBox(height: 20),

                          Row(
                            children: [
                              _buildSummary(
                                'Total Plans',
                                _plans.length.toString(),
                                Colors.blue,
                              ),
                              const SizedBox(width: 10),
                              _buildSummary(
                                'Ongoing',
                                _plans
                                    .where(
                                      (p) =>
                                          p.status == 'ongoing',
                                    )
                                    .length
                                    .toString(),
                                Colors.orange,
                              ),
                              const SizedBox(width: 10),
                              _buildSummary(
                                'Success',
                                _plans
                                    .where(
                                      (p) =>
                                          p.status == 'success',
                                    )
                                    .length
                                    .toString(),
                                Colors.green,
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          const Text(
                            'My Rescue Plans',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 12),

                          ..._plans.map(
                            (plan) => FoodRescuePlanCard(
                              plan: plan,
                              onEdit: () {
                                _showPlanForm(plan: plan);
                              },
                              onDelete: () {
                                _deletePlan(plan);
                              },
                              onStatusChange: () {
                                _updateStatus(plan);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading || _errorMessage != null
            ? null
            : () => _showPlanForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Plan'),
      ),
    );
  }

  Widget _buildSummary(
    String label,
    String value,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}