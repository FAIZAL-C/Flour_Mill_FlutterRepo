import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class AppState extends ChangeNotifier {
  static const _storageKey = 'wholesale_delivery_state_v1';

  final List<Product> _products = [];
  final List<Employee> _employees = [];
  final List<Order> _orders = [];

  AppUser? _session;

  List<Product> get products => List.unmodifiable(_products);
  List<Employee> get employees => List.unmodifiable(_employees);
  List<Order> get orders => List.unmodifiable(_orders);

  AppUser? get session => _session;

  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final persisted = PersistedData.tryDecode(prefs.getString(_storageKey));

    if (persisted == null) {
      _seed();
      await _persist(sessionUserId: null);
      return;
    }

    _products
      ..clear()
      ..addAll(persisted.products);
    _employees
      ..clear()
      ..addAll(persisted.employees);
    _orders
      ..clear()
      ..addAll(persisted.orders);

    if (persisted.sessionUserId != null) {
      _session = _resolveUserById(persisted.sessionUserId!);
    }

    notifyListeners();
  }

  void _seed() {
    _products
      ..clear()
      ..addAll(const [
        Product(id: 'p1', name: 'Wheat Flour', unit: 'kg', stockQty: 500),
        Product(id: 'p2', name: 'Rice Flour', unit: 'kg', stockQty: 300),
        Product(
          id: 'p3',
          name: 'Gram Flour (Besan)',
          unit: 'kg',
          stockQty: 250,
        ),
      ]);

    _employees
      ..clear()
      ..addAll(const [
        Employee(
          id: 'e1',
          name: 'Employee 1',
          username: 'emp1',
          password: '1234',
        ),
        Employee(
          id: 'e2',
          name: 'Employee 2',
          username: 'emp2',
          password: '1234',
        ),
      ]);

    _orders..clear();

    _session = null;
  }

  // -------------------- Auth --------------------

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    final trimmedUser = username.trim();
    if (trimmedUser.isEmpty) return false;

    // Admin (fixed)
    if (trimmedUser.toLowerCase() == 'admin' && password == 'admin123') {
      _session = const AppUser(
        id: 'admin',
        username: 'admin',
        password: 'admin123',
        role: UserRole.admin,
      );
      await _persist(sessionUserId: _session!.id);
      notifyListeners();
      return true;
    }

    final employee = _employees.firstWhereOrNull(
      (e) => e.username.toLowerCase() == trimmedUser.toLowerCase(),
    );

    if (employee == null) return false;
    if (employee.password != password) return false;

    _session = AppUser(
      id: 'emp:${employee.id}',
      username: employee.username,
      password: employee.password,
      role: UserRole.employee,
      employeeId: employee.id,
    );

    await _persist(sessionUserId: _session!.id);
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    _session = null;
    await _persist(sessionUserId: null);
    notifyListeners();
  }

  AppUser? _resolveUserById(String id) {
    if (id == 'admin') {
      return const AppUser(
        id: 'admin',
        username: 'admin',
        password: 'admin123',
        role: UserRole.admin,
      );
    }

    if (id.startsWith('emp:')) {
      final empId = id.substring('emp:'.length);
      final employee = _employees.firstWhereOrNull((e) => e.id == empId);
      if (employee == null) return null;
      return AppUser(
        id: 'emp:${employee.id}',
        username: employee.username,
        password: employee.password,
        role: UserRole.employee,
        employeeId: employee.id,
      );
    }

    return null;
  }

  // -------------------- Derived counts --------------------

  int reservedQtyForProduct(String productId) {
    return _orders
        .where((o) => o.productId == productId)
        .where((o) => o.employeeId != null)
        .where(
          (o) =>
              o.status == OrderStatus.assigned ||
              o.status == OrderStatus.ongoing,
        )
        .fold<int>(0, (sum, o) => sum + o.quantity);
  }

  int deliveredQtyForProduct(String productId) {
    return _orders
        .where((o) => o.productId == productId)
        .where((o) => o.status == OrderStatus.delivered)
        .fold<int>(0, (sum, o) => sum + o.quantity);
  }

  // -------------------- Product CRUD --------------------

  Future<void> addProduct({
    required String name,
    required String unit,
    required int stockQty,
  }) async {
    final id = _newId('p');
    _products.add(
      Product(id: id, name: name.trim(), unit: unit.trim(), stockQty: stockQty),
    );
    await _persist(sessionUserId: _session?.id);
    notifyListeners();
  }

  Future<void> updateProduct({
    required String productId,
    required String name,
    required String unit,
    required int stockQty,
  }) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx == -1) return;
    if (stockQty < 0) return;

    // stockQty here represents current wholesale stock (excluding reserved).
    _products[idx] = _products[idx].copyWith(
      name: name.trim(),
      unit: unit.trim(),
      stockQty: stockQty,
    );

    // If someone reduced stock below zero already prevented above; reserved is separate.
    // No additional constraint needed.

    await _persist(sessionUserId: _session?.id);
    notifyListeners();
  }

  Future<String?> deleteProduct(String productId) async {
    final hasActiveOrders = _orders.any(
      (o) => o.productId == productId && o.status != OrderStatus.cancelled,
    );
    if (hasActiveOrders) return 'Cannot delete: product has existing orders.';

    _products.removeWhere((p) => p.id == productId);
    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  // -------------------- Employee CRUD --------------------

  Future<String?> addEmployee({
    required String name,
    required String username,
    required String password,
  }) async {
    final u = username.trim();
    if (u.isEmpty) return 'Username required.';
    if (_employees.any((e) => e.username.toLowerCase() == u.toLowerCase())) {
      return 'Username already exists.';
    }

    final id = _newId('e');
    _employees.add(
      Employee(id: id, name: name.trim(), username: u, password: password),
    );
    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  Future<String?> updateEmployee({
    required String employeeId,
    required String name,
    required String username,
    required String password,
  }) async {
    final idx = _employees.indexWhere((e) => e.id == employeeId);
    if (idx == -1) return null;

    final u = username.trim();
    if (u.isEmpty) return 'Username required.';
    final usernameTaken = _employees.any(
      (e) => e.id != employeeId && e.username.toLowerCase() == u.toLowerCase(),
    );
    if (usernameTaken) return 'Username already exists.';

    _employees[idx] = Employee(
      id: employeeId,
      name: name.trim(),
      username: u,
      password: password,
    );

    // If current session is this employee, keep session valid.
    if (_session?.role == UserRole.employee &&
        _session?.employeeId == employeeId) {
      _session = AppUser(
        id: 'emp:$employeeId',
        username: u,
        password: password,
        role: UserRole.employee,
        employeeId: employeeId,
      );
    }

    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  Future<String?> deleteEmployee(String employeeId) async {
    final hasAssigned = _orders.any(
      (o) =>
          o.employeeId == employeeId &&
          (o.status == OrderStatus.assigned || o.status == OrderStatus.ongoing),
    );
    if (hasAssigned)
      return 'Cannot delete: employee has assigned/ongoing orders.';

    _employees.removeWhere((e) => e.id == employeeId);

    // Unassign historical delivered orders are kept as is.
    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  // -------------------- Orders --------------------

  Future<String?> createOrder({
    required String productId,
    required int quantity,
    required String shopName,
  }) async {
    if (quantity <= 0) return 'Quantity must be > 0.';
    if (_products.every((p) => p.id != productId)) return 'Invalid product.';

    final id = _newId('o');
    _orders.add(
      Order(
        id: id,
        productId: productId,
        quantity: quantity,
        shopName: shopName.trim(),
        status: OrderStatus.assigned,
        employeeId: null,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );

    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  Future<String?> assignOrder({
    required String orderId,
    required String employeeId,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return 'Order not found.';

    final order = _orders[idx];
    if (order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.delivered) {
      return 'Cannot assign: order is ${order.status.name}.';
    }

    if (_employees.every((e) => e.id != employeeId))
      return 'Employee not found.';

    // If already assigned to someone else, first unassign (return stock).
    if (order.employeeId != null && order.employeeId != employeeId) {
      await unassignOrder(orderId: orderId);
    }

    final productIdx = _products.indexWhere((p) => p.id == order.productId);
    if (productIdx == -1) return 'Product not found.';

    final available = _products[productIdx].stockQty;
    if (available < order.quantity) return 'Not enough wholesale stock.';

    _products[productIdx] = _products[productIdx].copyWith(
      stockQty: available - order.quantity,
    );
    _orders[idx] = order.copyWith(
      employeeId: employeeId,
      status: OrderStatus.assigned,
    );

    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  Future<String?> unassignOrder({required String orderId}) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return 'Order not found.';

    final order = _orders[idx];
    if (order.employeeId == null) return null;
    if (order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.delivered)
      return null;

    final productIdx = _products.indexWhere((p) => p.id == order.productId);
    if (productIdx != -1) {
      _products[productIdx] = _products[productIdx].copyWith(
        stockQty: _products[productIdx].stockQty + order.quantity,
      );
    }

    _orders[idx] = order.copyWith(
      clearEmployeeId: true,
      status: OrderStatus.assigned,
    );

    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  Future<String?> cancelOrder({required String orderId}) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return 'Order not found.';

    final order = _orders[idx];
    if (order.status == OrderStatus.delivered)
      return 'Cannot cancel: already delivered.';
    if (order.status == OrderStatus.cancelled) return null;

    if (order.employeeId != null) {
      final productIdx = _products.indexWhere((p) => p.id == order.productId);
      if (productIdx != -1) {
        _products[productIdx] = _products[productIdx].copyWith(
          stockQty: _products[productIdx].stockQty + order.quantity,
        );
      }
    }

    _orders[idx] = order.copyWith(status: OrderStatus.cancelled);

    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  Future<String?> employeeStartOngoing({
    required String orderId,
    required String employeeId,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return 'Order not found.';

    final order = _orders[idx];
    if (order.employeeId != employeeId) return 'Not your order.';
    if (order.status != OrderStatus.assigned) return null;

    _orders[idx] = order.copyWith(status: OrderStatus.ongoing);
    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  Future<String?> employeeMarkDelivered({
    required String orderId,
    required String employeeId,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return 'Order not found.';

    final order = _orders[idx];
    if (order.employeeId != employeeId) return 'Not your order.';
    if (order.status == OrderStatus.cancelled) return 'Order is cancelled.';
    if (order.status == OrderStatus.delivered) return null;

    _orders[idx] = order.copyWith(status: OrderStatus.delivered);
    await _persist(sessionUserId: _session?.id);
    notifyListeners();
    return null;
  }

  // -------------------- Persistence helpers --------------------

  String _newId(String prefix) {
    final r = Random();
    return '$prefix${DateTime.now().millisecondsSinceEpoch}${r.nextInt(9999)}';
  }

  Future<void> _persist({required String? sessionUserId}) async {
    final prefs = await SharedPreferences.getInstance();
    final data = PersistedData(
      products: List<Product>.from(_products),
      employees: List<Employee>.from(_employees),
      orders: List<Order>.from(_orders),
      sessionUserId: sessionUserId,
    );
    await prefs.setString(_storageKey, data.encode());
  }
}

extension _FirstWhereOrNull<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final item in this) {
      if (test(item)) return item;
    }
    return null;
  }
}
