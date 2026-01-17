import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';

class AdminEmployeesScreen extends StatelessWidget {
  const AdminEmployeesScreen({super.key});

  Future<void> _openEmployeeDialog(
    BuildContext context, {
    Employee? employee,
  }) async {
    final name = TextEditingController(text: employee?.name ?? '');
    final username = TextEditingController(text: employee?.username ?? '');
    final password = TextEditingController(text: employee?.password ?? '1234');
    final formKey = GlobalKey<FormState>();

    final state = context.read<AppState>();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(employee == null ? 'Add Employee' : 'Edit Employee'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: username,
                    decoration: const InputDecoration(labelText: 'Username'),
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: password,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator:
                        (v) => (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final ok = formKey.currentState?.validate() ?? false;
                if (!ok) return;

                String? err;
                if (employee == null) {
                  err = await state.addEmployee(
                    name: name.text,
                    username: username.text,
                    password: password.text,
                  );
                } else {
                  err = await state.updateEmployee(
                    employeeId: employee.id,
                    name: name.text,
                    username: username.text,
                    password: password.text,
                  );
                }

                if (!context.mounted) return;
                if (err != null) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(err)));
                  return;
                }
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    name.dispose();
    username.dispose();
    password.dispose();
  }

  int _activeCountForEmployee(AppState state, String employeeId) {
    return state.orders
        .where((o) => o.employeeId == employeeId)
        .where(
          (o) =>
              o.status == OrderStatus.assigned ||
              o.status == OrderStatus.ongoing,
        )
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final employees = state.employees;

        return Scaffold(
          body: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: employees.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final e = employees[i];
              final active = _activeCountForEmployee(state, e.id);
              return Card(
                child: ListTile(
                  title: Text(e.name),
                  subtitle: Text(
                    'Username: ${e.username}  •  Active orders: $active',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed:
                            () => _openEmployeeDialog(context, employee: e),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () async {
                          final msg = await state.deleteEmployee(e.id);
                          if (msg != null && context.mounted) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(msg)));
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openEmployeeDialog(context),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add Employee'),
          ),
        );
      },
    );
  }
}
