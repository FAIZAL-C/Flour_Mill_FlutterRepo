import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../screens/login_screen.dart';
import '../screens/admin/admin_home_screen.dart';
import '../screens/employee/employee_home_screen.dart';
import 'theme.dart';

class WholesaleDeliveryApp extends StatelessWidget {
  const WholesaleDeliveryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wholesale Delivery',
      theme: AppTheme.light(),
      home: Consumer<AppState>(
        builder: (context, state, _) {
          final session = state.session;
          if (session == null) return const LoginScreen();
          if (session.role == UserRole.admin) return const AdminHomeScreen();
          return const EmployeeHomeScreen();
        },
      ),
    );
  }
}
