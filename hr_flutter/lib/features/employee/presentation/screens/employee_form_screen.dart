import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../data/models/employee_model.dart';
import '../../data/repositories/employee_repository.dart';
import '../providers/employee_providers.dart';

/// Create/edit employee form (ADMIN only).
class EmployeeFormScreen extends ConsumerStatefulWidget {
  const EmployeeFormScreen({super.key, this.employeeId});

  final String? employeeId;

  @override
  ConsumerState<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends ConsumerState<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _position = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  String _role = 'STAFF';
  String? _departmentId;
  bool _saving = false;
  bool _initialized = false;

  bool get isEdit => widget.employeeId != null;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _position.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  void _hydrate(Employee e) {
    if (_initialized) return;
    _initialized = true;
    _firstName.text = e.firstName;
    _lastName.text = e.lastName;
    _email.text = e.email;
    _position.text = e.position ?? '';
    _phone.text = e.phone ?? '';
    _address.text = e.address ?? '';
    _role = e.role;
    _departmentId = e.departmentId;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final repo = ref.read(employeeRepositoryProvider);
    final employee = Employee(
      id: widget.employeeId ?? '',
      firstName: _firstName.text.trim(),
      lastName: _lastName.text.trim(),
      email: _email.text.trim(),
      role: _role,
      position: _position.text.trim().isEmpty ? null : _position.text.trim(),
      departmentId: _departmentId,
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      address: _address.text.trim().isEmpty ? null : _address.text.trim(),
    );

    final result = isEdit
        ? await repo.update(employee)
        : await repo.create(employee: employee, password: _password.text);

    if (!mounted) return;
    setState(() => _saving = false);

    result.when(
      success: (_) {
        ref.invalidate(employeeListProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEdit ? 'Employee updated' : 'Employee created'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/profile/employees');
      },
      failure: (f) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final departments = ref.watch(departmentListProvider);

    // Hydrate when editing and the record arrives.
    if (isEdit) {
      ref.listen(employeeDetailProvider(widget.employeeId), (_, next) {
        next.whenData((e) {
          if (e != null) _hydrate(e);
        });
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Employee' : 'New Employee'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section('Personal information'),
            _field(
              controller: _firstName,
              label: 'First name *',
              validator: _required,
            ),
            _field(
              controller: _lastName,
              label: 'Last name *',
              validator: _required,
            ),
            _field(
              controller: _email,
              label: 'Email *',
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
            ),
            _field(
              controller: _phone,
              label: 'Phone',
              keyboardType: TextInputType.phone,
            ),
            _field(controller: _address, label: 'Address'),

            _section('Employment'),
            _field(controller: _position, label: 'Position'),
            _dropdown(
              label: 'Department',
              value: _departmentId,
              items: departments.maybeWhen(
                data: (d) => d,
                orElse: () => [],
              ),
            ),
            _dropdown(
              label: 'Role *',
              value: _role,
              items: const [],
              isRole: true,
            ),
            if (!isEdit)
              _field(
                controller: _password,
                label: 'Password * (min 8 chars)',
                obscure: true,
                validator: (v) =>
                    (v == null || v.length < 8) ? 'Minimum 8 characters' : null,
              ),

            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(isEdit ? 'Save Changes' : 'Create Employee'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Text(title.toUpperCase(), style: AppTextStyles.label),
      );

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  Widget _field({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    bool obscure = false,
    String? Function(String?)? validator,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscure,
          decoration: InputDecoration(labelText: label),
          validator: validator,
        ),
      );

  Widget _dropdown({
    required String label,
    required String? value,
    required List<Department> items,
    bool isRole = false,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<String>(
          key: ValueKey(isRole ? _role : _departmentId),
          initialValue: isRole ? _role : value,
          decoration: InputDecoration(labelText: label),
          items: isRole
              ? ['STAFF', 'MANAGER', 'ADMIN']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList()
              : [
                  const DropdownMenuItem(value: null, child: Text('None')),
                  ...items
                      .map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))),
                ],
          onChanged: (v) => setState(() {
            if (isRole) {
              _role = v ?? 'STAFF';
            } else {
              _departmentId = v;
            }
          }),
        ),
      );
}
