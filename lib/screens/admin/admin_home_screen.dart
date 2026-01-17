import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import 'admin_orders_screen.dart';
import 'admin_products_screen.dart';
import 'admin_employees_screen.dart';
import 'admin_history_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      AdminProductsScreen(),
      AdminEmployeesScreen(),
      AdminOrdersScreen(),
      AdminHistoryScreen(),
    ];

    final titles = const ['Products', 'Employees', 'Orders', 'History'];

    return Scaffold(
      appBar: AppBar(
        title: Text('Admin • ${titles[_index]}'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => context.read<AppState>().logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Products',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            label: 'Employees',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
