// lib/features/attendance/presentation/add_attendance_record_page.dart
//
// A standalone page (Admin/Manager only) to manually add or update an
// attendance record for any employee.
//
// Flow:
//   1. Pick employee from searchable dropdown (loaded from /api/v1/employees/)
//   2. Pick date (defaults to today)
//   3. Set check-in time, check-out time (optional), and status
//   4. Submit → POST /api/v1/attendance/admin/add

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../core/theme/app_theme.dart';
import '../../employee/data/employee_api_service.dart';
import '../../employee/data/models/employee_model.dart';
import '../data/attendance_api_service.dart';

class AddAttendanceRecordPage extends StatefulWidget {
  const AddAttendanceRecordPage({super.key});

  @override
  State<AddAttendanceRecordPage> createState() =>
      _AddAttendanceRecordPageState();
}

class _AddAttendanceRecordPageState extends State<AddAttendanceRecordPage> {
  final _formKey = GlobalKey<FormState>();

  // ── State ──────────────────────────────────────────────────────
  List<Employee> _employees      = [];
  List<Employee> _filtered       = [];
  Employee?      _selectedEmployee;
  DateTime       _selectedDate   = DateTime.now();
  TimeOfDay?     _checkInTime;
  TimeOfDay?     _checkOutTime;
  String         _status         = 'PRESENT';
  bool           _loadingEmployees = true;
  bool           _submitting     = false;
  String         _employeeSearch = '';
  final _searchCtrl = TextEditingController();

  static const List<String> _statuses = ['PRESENT', 'LATE', 'ABSENT'];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    final result = await GetIt.instance<EmployeeApiService>().getEmployees();
    result.fold(
      (failure) {
        if (mounted) {
          setState(() => _loadingEmployees = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(failure.message),
            backgroundColor: AppColors.error,
          ));
        }
      },
      (list) {
        if (mounted) {
          setState(() {
            _employees       = list;
            _filtered        = list;
            _loadingEmployees = false;
          });
        }
      },
    );
  }

  void _filterEmployees(String query) {
    final q = query.toLowerCase().trim();
    setState(() {
      _employeeSearch = query;
      _filtered = q.isEmpty
          ? _employees
          : _employees.where((e) {
              return e.fullName.toLowerCase().contains(q) ||
                  e.email.toLowerCase().contains(q) ||
                  e.position.toLowerCase().contains(q);
            }).toList();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime({required bool isCheckIn}) async {
    final initial = isCheckIn
        ? (_checkInTime ?? const TimeOfDay(hour: 8, minute: 0))
        : (_checkOutTime ?? const TimeOfDay(hour: 17, minute: 0));
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isCheckIn) {
          _checkInTime = picked;
        } else {
          _checkOutTime = picked;
        }
      });
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedEmployee == null) {
      _showError('Please select an employee.');
      return;
    }

    setState(() => _submitting = true);
    final result = await GetIt.instance<AttendanceApiService>()
        .adminAddAttendance(
      employeeId:   _selectedEmployee!.id!,
      date:         _fmtDate(_selectedDate),
      checkInTime:  _checkInTime  != null ? _fmtTime(_checkInTime!)  : null,
      checkOutTime: _checkOutTime != null ? _fmtTime(_checkOutTime!) : null,
      status:       _status,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    result.fold(
      (failure) => _showError(failure.message),
      (record) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Record saved for ${record.employeeName} on ${record.date}',
              ),
            ),
          ]),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ));
        // Return true so the caller can refresh the team list
        Navigator.pop(context, true);
      },
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_outline, color: Colors.white, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(msg)),
      ]),
      backgroundColor: AppColors.error,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background(context),
      appBar: AppBar(
        backgroundColor: AppTheme.surface(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: AppTheme.textPrimary(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.edit_calendar_rounded,
                  color: AppColors.primary, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add Attendance Record',
                    style: AppTextStyles.titleMedium
                        .copyWith(color: AppTheme.textPrimary(context))),
                Text('Admin / Manager only',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppTheme.textSecondary(context),
                        fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
      body: _loadingEmployees
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  // ── Section: Employee ───────────────────────────
                  _sectionLabel(context, 'SELECT EMPLOYEE'),
                  const SizedBox(height: 8),
                  _buildEmployeePicker(context),
                  const SizedBox(height: 20),

                  // ── Section: Date ───────────────────────────────
                  _sectionLabel(context, 'ATTENDANCE DATE'),
                  const SizedBox(height: 8),
                  _buildDatePicker(context),
                  const SizedBox(height: 20),

                  // ── Section: Times ──────────────────────────────
                  _sectionLabel(context, 'CHECK-IN / CHECK-OUT TIMES'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                          child: _buildTimePicker(context,
                              label: 'Check In',
                              time: _checkInTime,
                              icon: Icons.login_rounded,
                              color: AppColors.success,
                              isCheckIn: true)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _buildTimePicker(context,
                              label: 'Check Out',
                              time: _checkOutTime,
                              icon: Icons.logout_rounded,
                              color: AppColors.error,
                              isCheckIn: false)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Section: Status ─────────────────────────────
                  _sectionLabel(context, 'STATUS'),
                  const SizedBox(height: 8),
                  _buildStatusPicker(context),
                  const SizedBox(height: 32),

                  // ── Submit button ───────────────────────────────
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      style: AppTheme.primaryButtonStyle(),
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.save_rounded,
                              color: Colors.white, size: 20),
                      label: Text(
                        _submitting ? 'Saving…' : 'Save Attendance Record',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  // ── Employee picker ─────────────────────────────────────────────
  Widget _buildEmployeePicker(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecorationOf(context, radius: 14),
      child: Column(
        children: [
          // Search field
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by name, email or position…',
                hintStyle: AppTextStyles.bodySmall
                    .copyWith(color: AppTheme.textSecondary(context)),
                prefixIcon: Icon(Icons.search_rounded,
                    size: 18, color: AppTheme.textSecondary(context)),
                suffixIcon: _employeeSearch.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear_rounded,
                            size: 16,
                            color: AppTheme.textSecondary(context)),
                        onPressed: () {
                          _searchCtrl.clear();
                          _filterEmployees('');
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                filled: true,
                fillColor: AppTheme.background(context),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: AppTheme.border(context))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: AppTheme.border(context))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.primary)),
              ),
              onChanged: _filterEmployees,
            ),
          ),
          Divider(height: 1, color: AppTheme.border(context)),

          // List (max 220px scrollable)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: _filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text('No employees found',
                          style: AppTextStyles.bodySmall.copyWith(
                              color: AppTheme.textSecondary(context))),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) {
                      final emp    = _filtered[i];
                      final sel    = _selectedEmployee?.id == emp.id;
                      final initials = _initials(emp.fullName);
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedEmployee = emp),
                        child: Container(
                          color: sel
                              ? AppColors.primaryLight
                              : Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: sel
                                    ? AppColors.primary
                                    : AppColors.primaryLight,
                                child: Text(initials,
                                    style: TextStyle(
                                      color: sel
                                          ? Colors.white
                                          : AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11,
                                    )),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(emp.fullName,
                                        style:
                                            AppTextStyles.bodyMedium.copyWith(
                                          color: AppTheme.textPrimary(
                                              context),
                                          fontWeight: FontWeight.w600,
                                        )),
                                    Text(
                                      '${emp.position}  •  ${emp.role}',
                                      style: AppTextStyles.bodySmall.copyWith(
                                          color: AppTheme.textSecondary(
                                              context)),
                                    ),
                                  ],
                                ),
                              ),
                              if (sel)
                                const Icon(Icons.check_circle_rounded,
                                    color: AppColors.primary, size: 18),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Selected display
          if (_selectedEmployee != null) ...[
            Divider(height: 1, color: AppTheme.border(context)),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(14)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_pin_circle_rounded,
                      color: AppColors.primary, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Selected: ${_selectedEmployee!.fullName}  (${_selectedEmployee!.email})',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Date picker ─────────────────────────────────────────────────
  Widget _buildDatePicker(BuildContext context) {
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: AppTheme.cardDecorationOf(context, radius: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.calendar_month_rounded,
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Date',
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppTheme.textSecondary(context))),
                  const SizedBox(height: 2),
                  Text(_fmtDate(_selectedDate),
                      style: AppTextStyles.titleMedium.copyWith(
                          color: AppTheme.textPrimary(context))),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: AppTheme.textSecondary(context)),
          ],
        ),
      ),
    );
  }

  // ── Time picker tile ────────────────────────────────────────────
  Widget _buildTimePicker(
    BuildContext context, {
    required String   label,
    required TimeOfDay? time,
    required IconData icon,
    required Color    color,
    required bool     isCheckIn,
  }) {
    return GestureDetector(
      onTap: () => _pickTime(isCheckIn: isCheckIn),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: AppTheme.cardDecorationOf(context, radius: 12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppTheme.textSecondary(context))),
                  const SizedBox(height: 2),
                  Text(
                    time != null ? _fmtTime(time) : '--:--',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: time != null
                          ? AppTheme.textPrimary(context)
                          : AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            if (time != null)
              GestureDetector(
                onTap: () => setState(() {
                  if (isCheckIn) {
                    _checkInTime = null;
                  } else {
                    _checkOutTime = null;
                  }
                }),
                child: Icon(Icons.close_rounded,
                    size: 16, color: AppTheme.textSecondary(context)),
              ),
          ],
        ),
      ),
    );
  }

  // ── Status picker ───────────────────────────────────────────────
  Widget _buildStatusPicker(BuildContext context) {
    return Row(
      children: _statuses.map((s) {
        final sel   = _status == s;
        final color = _statusColor(s);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
                right: s != _statuses.last ? 8 : 0),
            child: GestureDetector(
              onTap: () => setState(() => _status = s),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: sel ? color.withValues(alpha: 0.12) : AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel ? color : AppTheme.border(context),
                    width: sel ? 2 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(_statusIcon(s),
                        color: sel ? color : AppTheme.textSecondary(context),
                        size: 22),
                    const SizedBox(height: 4),
                    Text(s,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sel
                              ? color
                              : AppTheme.textSecondary(context),
                        )),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────
  Widget _sectionLabel(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppTheme.textSecondary(context),
        letterSpacing: 1.1,
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.trim().isNotEmpty ? name[0].toUpperCase() : 'U';
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'PRESENT': return AppColors.success;
      case 'LATE':    return AppColors.warning;
      default:        return AppColors.error;
    }
  }

  IconData _statusIcon(String s) {
    switch (s) {
      case 'PRESENT': return Icons.check_circle_outline_rounded;
      case 'LATE':    return Icons.watch_later_outlined;
      default:        return Icons.cancel_outlined;
    }
  }
}
