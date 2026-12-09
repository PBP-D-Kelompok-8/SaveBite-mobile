import 'package:flutter/material.dart';
import 'package:savebite_mobile/request_board/models/food_request.dart';
import 'package:savebite_mobile/request_board/theme/request_board_tokens.dart';
import 'package:savebite_mobile/request_board/widgets/request_card.dart';
import 'package:savebite_mobile/request_board/widgets/savebite_board_components.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';

/// Nilai gabungan filter Request Board yang diterapkan secara atomik dari
/// Modal Bottom Sheet Filter (`667:1985`).
class RequestFilterValues {
  final String query;
  final String? status;
  final bool mineOnly;
  final String sort;

  const RequestFilterValues({
    required this.query,
    required this.status,
    required this.mineOnly,
    required this.sort,
  });
}

/// Toolbar ringkas 1 baris dengan ringkasan filter aktif dan tombol gradien
/// *Filter* yang membuka Modal Bottom Sheet Filter sesuai Figma (`667:1985`).
class RequestFilterBar extends StatelessWidget {
  static const int _maxQueryLength = 120;

  final String initialQuery;
  final int resetVersion;
  final String? selectedStatus;
  final bool mineOnly;
  final bool isAuthenticated;
  final String selectedSort;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<bool> onMineChanged;
  final ValueChanged<String> onSortChanged;
  final ValueChanged<RequestFilterValues>? onApplyFilters;
  final VoidCallback? onResetFilters;

  const RequestFilterBar({
    super.key,
    this.initialQuery = '',
    this.resetVersion = 0,
    this.selectedStatus,
    this.mineOnly = false,
    this.isAuthenticated = true,
    this.selectedSort = 'newest',
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onMineChanged,
    required this.onSortChanged,
    this.onApplyFilters,
    this.onResetFilters,
  });

  bool get _hasActiveFilter =>
      initialQuery.trim().isNotEmpty ||
      selectedStatus != null ||
      (isAuthenticated && mineOnly) ||
      selectedSort != 'newest';

  String _sortLabel(String sort) {
    return sort == 'oldest' ? 'Terlama' : 'Terbaru';
  }

  String _buildSummaryText() {
    final parts = <String>[
      selectedStatus != null
          ? requestStatusLabel(selectedStatus!)
          : 'Semua status',
      _sortLabel(selectedSort),
    ];

    if (isAuthenticated && mineOnly) {
      parts.add('Permintaan Saya');
    }

    final trimmedQuery = initialQuery.trim();
    if (trimmedQuery.isNotEmpty) {
      parts.add('"$trimmedQuery"');
    }

    return parts.join(' · ');
  }

  Future<void> _openFilterSheet(BuildContext context) async {
    final openedResetVersion = resetVersion;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SaveBiteColors.inkLight,
      shape: const RoundedRectangleBorder(
        borderRadius: RequestBoardRadii.sheetTopBorder,
      ),
      builder: (sheetContext) {
        return _RequestFilterSheet(
          initialQuery: initialQuery,
          initialStatus: filterStatusChoices.contains(selectedStatus)
              ? selectedStatus
              : null,
          initialMineOnly: isAuthenticated && mineOnly,
          isAuthenticated: isAuthenticated,
          initialSort: sortChoices.contains(selectedSort)
              ? selectedSort
              : sortChoices.first,
          maxQueryLength: _maxQueryLength,
          onReset: () {
            Navigator.of(sheetContext).pop();
            if (onResetFilters != null) {
              onResetFilters!();
              return;
            }
            onSearchChanged('');
            onStatusChanged(null);
            if (isAuthenticated) {
              onMineChanged(false);
            }
            onSortChanged('newest');
          },
          onApply: (values) {
            Navigator.of(sheetContext).pop();
            if (resetVersion != openedResetVersion) {
              return;
            }
            if (onApplyFilters != null) {
              onApplyFilters!(values);
              return;
            }
            onSearchChanged(values.query);
            onStatusChanged(values.status);
            if (isAuthenticated) {
              onMineChanged(values.mineOnly);
            }
            onSortChanged(values.sort);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: SaveBiteColors.inkLight,
        borderRadius: RequestBoardRadii.controlBorder,
        border: Border.all(
          color: SaveBiteColors.inkDark,
          width: RequestBoardBorders.thickWidth,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _buildSummaryText(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SaveBiteColors.inkDark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SaveBiteFilterGradientButton(
            label: 'Filter',
            hasActiveFilter: _hasActiveFilter,
            onPressed: () => _openFilterSheet(context),
          ),
        ],
      ),
    );
  }
}

class _RequestFilterSheet extends StatefulWidget {
  final String initialQuery;
  final String? initialStatus;
  final bool initialMineOnly;
  final bool isAuthenticated;
  final String initialSort;
  final int maxQueryLength;
  final VoidCallback onReset;
  final ValueChanged<RequestFilterValues> onApply;

  const _RequestFilterSheet({
    required this.initialQuery,
    required this.initialStatus,
    required this.initialMineOnly,
    required this.isAuthenticated,
    required this.initialSort,
    required this.maxQueryLength,
    required this.onReset,
    required this.onApply,
  });

  @override
  State<_RequestFilterSheet> createState() => _RequestFilterSheetState();
}

class _RequestFilterSheetState extends State<_RequestFilterSheet> {
  late final TextEditingController _searchController;
  late String? _draftStatus;
  late bool _draftMineOnly;
  late String _draftSort;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _draftStatus = widget.initialStatus;
    _draftMineOnly = widget.initialMineOnly;
    _draftSort = widget.initialSort;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  InputDecoration _sheetInputDecoration({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return SaveBiteTheme.inputDecoration(
      hintText: hintText,
      suffixIcon: suffixIcon,
    ).copyWith(
      prefixIcon: prefixIcon,
      counterText: '',
      hintStyle: TextStyle(
        color: SaveBiteColors.inkDark.withValues(alpha: 0.55),
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
  }

  void _submit() {
    final trimmed = _searchController.text.trim();
    final bounded = trimmed.length > widget.maxQueryLength
        ? trimmed.substring(0, widget.maxQueryLength)
        : trimmed;

    widget.onApply(
      RequestFilterValues(
        query: bounded,
        status: _draftStatus,
        mineOnly: widget.isAuthenticated && _draftMineOnly,
        sort: _draftSort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: SaveBiteColors.line,
                    borderRadius: RequestBoardRadii.pillBorder,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filter permintaan',
                      style: TextStyle(
                        color: SaveBiteColors.inkDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup filter',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: SaveBiteColors.inkDark,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _SheetFieldLabel('Pencarian'),
              const SizedBox(height: 6),
              TextField(
                controller: _searchController,
                maxLength: widget.maxQueryLength,
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
                decoration: _sheetInputDecoration(
                  hintText: 'Cari judul, bahan makanan, atau lokasi...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: SaveBiteColors.inkDark,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: SaveBiteColors.inkDark,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 14),
              const _SheetFieldLabel('Status'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String?>(
                initialValue: _draftStatus,
                isExpanded: true,
                dropdownColor: SaveBiteColors.inkLight,
                style: const TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _sheetInputDecoration(hintText: 'Semua status'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Semua status'),
                  ),
                  ...filterStatusChoices.map((status) {
                    return DropdownMenuItem<String?>(
                      value: status,
                      child: Text(requestStatusLabel(status)),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() => _draftStatus = value);
                },
              ),
              const SizedBox(height: 14),
              const _SheetFieldLabel('Urutkan'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _draftSort,
                isExpanded: true,
                dropdownColor: SaveBiteColors.inkLight,
                style: const TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _sheetInputDecoration(hintText: 'Terbaru'),
                items: sortChoices.map((sort) {
                  return DropdownMenuItem<String>(
                    value: sort,
                    child: Text(sort == 'oldest' ? 'Terlama' : 'Terbaru'),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _draftSort = value);
                  }
                },
              ),
              const SizedBox(height: 14),
              const _SheetFieldLabel('Kepemilikan'),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  avatar: Icon(
                    Icons.person_outline,
                    size: 18,
                    color: widget.isAuthenticated
                        ? (_draftMineOnly
                              ? SaveBiteColors.inkLight
                              : SaveBiteColors.accentDarkGreen)
                        : SaveBiteColors.inkDark.withValues(alpha: 0.4),
                  ),
                  label: Text(
                    'Permintaan Saya',
                    style: TextStyle(
                      color: widget.isAuthenticated
                          ? (_draftMineOnly
                                ? SaveBiteColors.inkLight
                                : SaveBiteColors.inkDark)
                          : SaveBiteColors.inkDark.withValues(alpha: 0.45),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  selected: widget.isAuthenticated && _draftMineOnly,
                  selectedColor: SaveBiteColors.accentDarkGreen,
                  backgroundColor: SaveBiteColors.paper,
                  checkmarkColor: SaveBiteColors.inkLight,
                  side: BorderSide(
                    color: widget.isAuthenticated
                        ? SaveBiteColors.inkDark
                        : SaveBiteColors.inkDark.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                  onSelected: widget.isAuthenticated
                      ? (selected) {
                          setState(() => _draftMineOnly = selected);
                        }
                      : null,
                ),
              ),
              if (!widget.isAuthenticated) ...[
                const SizedBox(height: 4),
                Text(
                  'Masuk terlebih dahulu untuk menyaring permintaan milik Anda.',
                  style: TextStyle(
                    color: SaveBiteColors.inkDark.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SaveBiteOutlinedButton(
                      label: 'Reset',
                      fullWidth: true,
                      borderColor: SaveBiteColors.accentDarkGreen,
                      foregroundColor: SaveBiteColors.accentDarkGreen,
                      onPressed: widget.onReset,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SaveBiteSolidButton(
                      label: 'Terapkan',
                      fullWidth: true,
                      backgroundColor: SaveBiteColors.accentDarkGreen,
                      foregroundColor: SaveBiteColors.inkLight,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetFieldLabel extends StatelessWidget {
  final String text;

  const _SheetFieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: SaveBiteColors.inkDark,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
