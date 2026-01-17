import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';

class EmployeeOrdersScreen extends StatelessWidget {
  const EmployeeOrdersScreen({super.key});

  String _productName(AppState state, String productId) {
    return state.products
            .where((p) => p.id == productId)
            .map((p) => p.name)
            .firstOrNull ??
        productId;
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
        final session = state.session;
        final employeeId = session?.employeeId;
        if (employeeId == null) {
          return const Center(child: Text('No employee session.'));
        }

        final myOrders =
            state.orders.where((o) => o.employeeId == employeeId).toList()
              ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

        final active =
            myOrders
                .where(
                  (o) =>
                      o.status == OrderStatus.assigned ||
                      o.status == OrderStatus.ongoing,
                )
                .toList();
        final delivered =
            myOrders.where((o) => o.status == OrderStatus.delivered).toList();

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Text(
              'Active Orders',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (active.isEmpty)
              const Card(
                child: ListTile(title: Text('No active orders assigned.')),
              )
            else
              ...active.map((o) {
                final p = _productName(state, o.productId);
                return Card(
                  child: ListTile(
                    title: Text('$p • ${o.quantity}'),
                    subtitle: Text('Shop: ${o.shopName}'),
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
                        TextButton(
                          onPressed:
                              o.status == OrderStatus.assigned
                                  ? () => state.employeeStartOngoing(
                                    orderId: o.id,
                                    employeeId: employeeId,
                                  )
                                  : null,
                          child: const Text('Start'),
                        ),
                        FilledButton(
                          onPressed:
                              (o.status == OrderStatus.assigned ||
                                      o.status == OrderStatus.ongoing)
                                  ? () => state.employeeMarkDelivered(
                                    orderId: o.id,
                                    employeeId: employeeId,
                                  )
                                  : null,
                          child: const Text('Delivered'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 16),
            Text('Delivered', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (delivered.isEmpty)
              const Card(
                child: ListTile(title: Text('No delivered orders yet.')),
              )
            else
              ...delivered.map((o) {
                final p = _productName(state, o.productId);
                return Card(
                  child: ListTile(
                    title: Text('$p • ${o.quantity}'),
                    subtitle: Text('Shop: ${o.shopName}'),
                    leading: Chip(
                      label: const Text('DELIVERED'),
                      labelStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                      backgroundColor: _statusColor(
                        context,
                        OrderStatus.delivered,
                      ),
                    ),
                  ),
                );
              }),
          ],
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
