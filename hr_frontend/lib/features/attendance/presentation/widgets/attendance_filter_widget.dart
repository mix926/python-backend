import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class AttendanceFilterWidget extends StatefulWidget {
  final String? initialDateFrom;
  final String? initialDateTo;
  final Set<String>? initialStatusFilter;
  final String? initialSearchQuery;
  final Function(String?, String?, Set<String>?, String?) onApplyFilter;

  const AttendanceFilterWidget({
    super.key,
    this.initialDateFrom,
    this.initialDateTo,
    this.initialStatusFilter,
    this.initialSearchQuery,
    required this.onApplyFilter,
  });

  @override
  State<AttendanceFilterWidget> createState() => _AttendanceFilterWidgetState();
}

class _AttendanceFilterWidgetState extends State<AttendanceFilterWidget> {
  late String? _dateFrom;
  late String? _dateTo;
  late Set<String> _statusFilter;
  late TextEditingController _searchController;

  static const List<String> _statusOptions = [
    'PRESENT',
    'LATE',
    'ABSENT',
    'NOT_CHECKED_IN',
  ];

  static const Map<String, String> _statusLabels = {
    'PRESENT': 'Present',
    'LATE': 'Late',
    'ABSENT': 'Absent',
    'NOT_CHECKED_IN': 'Not Checked In',
  };

  static const Map<String, Color> _statusColors = {
    'PRESENT': AppColors.success,
    'LATE': AppColors.warning,
    'ABSENT': AppColors.error,
    'NOT_CHECKED_IN': AppColors.textSecondary,
  };

  @override
  void initState() {
    super.initState();
    _dateFrom = widget.initialDateFrom;
    _dateTo = widget.initialDateTo;
    _statusFilter = widget.initialStatusFilter?.toSet() ?? {};
    _searchController = TextEditingController(text: widget.initialSearchQuery ?? '');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateFrom() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateFrom != null
          ? DateTime.parse(_dateFrom!)
          : DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dateFrom = _formatDate(picked);
      });
    }
  }

  Future<void> _pickDateTo() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTo != null
          ? DateTime.parse(_dateTo!)
          : DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dateTo = _formatDate(picked);
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _displayDate(String? date) {
    if (date == null) return 'Select date';
    try {
      final d = DateTime.parse(date);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return date;
    }
  }

  void _resetFilters() {
    setState(() {
      _dateFrom = null;
      _dateTo = null;
      _statusFilter.clear();
      _searchController.clear();
    });
  }

  void _applyFilters() {
    widget.onApplyFilter(
      _dateFrom,
      _dateTo,
      _statusFilter.isNotEmpty ? _statusFilter : null,
      _searchController.text.isNotEmpty ? _searchController.text : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        border: Border(
          bottom: BorderSide(color: AppTheme.border(context)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'FILTERS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary(context),
                letterSpacing: 1.2,
              ),
            ),
          ),

          // ── Search Bar ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or ID...',
                hintStyle: TextStyle(color: AppTheme.textSecondary(context)),
                prefixIcon: Icon(Icons.search_rounded,
                    color: AppTheme.textSecondary(context), size: 20),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.border(context)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.border(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
              style: TextStyle(color: AppTheme.textPrimary(context)),
            ),
          ),

          const SizedBox(height: 12),

          // ── Date Range ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _buildDateButton(
                    label: 'From',
                    date: _dateFrom,
                    display: _displayDate(_dateFrom),
                    onTap: _pickDateFrom,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildDateButton(
                    label: 'To',
                    date: _dateTo,
                    display: _displayDate(_dateTo),
                    onTap: _pickDateTo,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Status Filter Chips ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _statusOptions.map((status) {
                final isSelected = _statusFilter.contains(status);
                return FilterChip(
                  label: Text(
                    _statusLabels[status] ?? status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : _statusColors[status],
                    ),
                  ),
                  selected: isSelected,
                  backgroundColor: AppTheme.background(context),
                  selectedColor: _statusColors[status],
                  side: BorderSide(
                    color: isSelected
                        ? Colors.transparent
                        : AppTheme.border(context),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _statusFilter.add(status);
                      } else {
                        _statusFilter.remove(status);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 14),

          // ── Action Buttons ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Reset'),
                  onPressed: _resetFilters,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Apply'),
                    onPressed: _applyFilters,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateButton({
    required String label,
    required String? date,
    required String display,
    required VoidCallback onTap,
  }) {
    final isActive = date != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryLight
              : AppTheme.background(context),
          border: Border.all(
            color: isActive
                ? AppColors.primary
                : AppTheme.border(context),
            width: isActive ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isActive
                    ? AppColors.primary
                    : AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              display,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
