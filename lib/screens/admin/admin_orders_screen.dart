import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  Future<void> _openCreateOrderDialog(BuildContext context) async {
    final state = context.read<AppState>();

    String? productId = state.products.isEmpty ? null : state.products.first.id;
    final qty = TextEditingController(text: '1');
    final shop = TextEditingController(text: '');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create Order'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: productId,
                    items:
                        state.products
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name),
                              ),
                            )
                            .toList(),
                    onChanged: (v) => productId = v,
                    decoration: const InputDecoration(labelText: 'Product'),
                    validator: (v) => v == null ? 'Select a product' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: qty,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null) return 'Enter a number';
                      if (n <= 0) return 'Must be > 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: shop,
                    decoration: const InputDecoration(
                      labelText: 'Retail shop name',
                    ),
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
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

                final err = await state.createOrder(
                  productId: productId!,
                  quantity: int.parse(qty.text.trim()),
                  shopName: shop.text,
                );

                if (!context.mounted) return;
                if (err != null) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(err)));
                  return;
                }

                Navigator.pop(context);
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );

    qty.dispose();
    shop.dispose();
  }

  String _productName(AppState state, String productId) {
    return state.products
            .where((p) => p.id == productId)
            .map((p) => p.name)
            .firstOrNull ??
        productId;
  }

  String _employeeName(AppState state, String? employeeId) {
    if (employeeId == null) return 'Unassigned';
    return state.employees
            .where((e) => e.id == employeeId)
            .map((e) => e.name)
            .firstOrNull ??
        employeeId;
  }

  Future<void> _openAssignDialog(
    BuildContext context, {
    required Order order,
  }) async {
    final state = context.read<AppState>();

    if (state.employees.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add employees first.')));
      return;
    }

    String employeeId = order.employeeId ?? state.employees.first.id;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Assign Order'),
          content: DropdownButtonFormField<String>(
            value: employeeId,
            items:
                state.employees
                    .map(
                      (e) => DropdownMenuItem(value: e.id, child: Text(e.name)),
                    )
                    .toList(),
            onChanged: (v) {
              if (v != null) employeeId = v;
            },
            decoration: const InputDecoration(labelText: 'Employee'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final err = await state.assignOrder(
                  orderId: order.id,
                  employeeId: employeeId,
                );
                if (!context.mounted) return;
                if (err != null) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(err)));
                  return;
                }
                Navigator.pop(context);
              },
              child: const Text('Assign'),
            ),
          ],
        );
      },
    );
  }

  Color _statusColor(BuildContext context, OrderStatus status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      OrderStatus.assigned => scheme.primary,
      OrderStatus.ongoing => scheme.tertiary,
      OrderStatus.delivered => scheme.secondary,
      OrderStatus.cancelled => scheme.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final orders = [...state.orders]
          ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

        return Scaffold(
          body: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final o = orders[i];
              final productName = _productName(state, o.productId);
              final employeeName = _employeeName(state, o.employeeId);

              return Card(
                child: ListTile(
                  title: Text('$productName • ${o.quantity}'),
                  subtitle: Text(
                    'Shop: ${o.shopName}  •  Employee: $employeeName',
                  ),
                  leading: Chip(
                    label: Text(o.status.name.toUpperCase()),
                    labelStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                    backgroundColor: _statusColor(context, o.status),
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      IconButton(
                        tooltip: 'Assign',
                        onPressed:
                            (o.status == OrderStatus.cancelled ||
                                    o.status == OrderStatus.delivered)
                                ? null
                                : () => _openAssignDialog(context, order: o),
                        icon: const Icon(Icons.assignment_ind_outlined),
                      ),
                      IconButton(
                        tooltip: 'Unassign',
                        onPressed:
                            (o.employeeId == null ||
                                    o.status == OrderStatus.cancelled ||
                                    o.status == OrderStatus.delivered)
                                ? null
                                : () async {
                                  final err = await state.unassignOrder(
                                    orderId: o.id,
                                  );
                                  if (err != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(err)),
                                    );
                                  }
                                },
                        icon: const Icon(Icons.link_off_outlined),
                      ),
                      IconButton(
                        tooltip: 'Cancel',
                        onPressed:
                            (o.status == OrderStatus.cancelled ||
                                    o.status == OrderStatus.delivered)
                                ? null
                                : () async {
                                  final err = await state.cancelOrder(
                                    orderId: o.id,
                                  );
                                  if (err != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(err)),
                                    );
                                  }
                                },
                        icon: const Icon(Icons.cancel_outlined),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed:
                state.products.isEmpty
                    ? null
                    : () => _openCreateOrderDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Create Order'),
          ),
        );
      },
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final it = iterator;
    if (!it.moveNext()) return null;
    return it.current;
  }
}
