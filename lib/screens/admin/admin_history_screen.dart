import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';

class AdminHistoryScreen extends StatelessWidget {
  const AdminHistoryScreen({super.key});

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

  Color _statusColor(BuildContext context, OrderStatus status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      OrderStatus.delivered => scheme.secondary,
      OrderStatus.cancelled => scheme.error,
      _ => scheme.primary,
    };
  }

  Widget _buildList(
    BuildContext context, {
    required AppState state,
    required List<Order> orders,
    required String emptyText,
  }) {
    if (orders.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [Card(child: ListTile(title: Text(emptyText)))],
      );
    }

    return ListView.separated(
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
            subtitle: Text('Shop: ${o.shopName}  •  Employee: $employeeName'),
            leading: Chip(
              label: Text(o.status.name.toUpperCase()),
              labelStyle: TextStyle(
                color: Theme.of(context).colorScheme.onPrimary,
              ),
              backgroundColor: _statusColor(context, o.status),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final delivered =
            state.orders
                .where((o) => o.status == OrderStatus.delivered)
                .toList()
              ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

        final cancelled =
            state.orders
                .where((o) => o.status == OrderStatus.cancelled)
                .toList()
              ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              const Material(
                child: TabBar(
                  tabs: [Tab(text: 'Delivered'), Tab(text: 'Cancelled')],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildList(
                      context,
                      state: state,
                      orders: delivered,
                      emptyText: 'No delivered orders yet.',
                    ),
                    _buildList(
                      context,
                      state: state,
                      orders: cancelled,
                      emptyText: 'No cancelled orders yet.',
                    ),
                  ],
                ),
              ),
            ],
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
