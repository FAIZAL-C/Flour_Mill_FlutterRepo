import 'dart:convert';

enum UserRole { admin, employee }

enum OrderStatus { assigned, ongoing, delivered, cancelled }

class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.password,
    required this.role,
    this.employeeId,
  });

  final String id;
  final String username;
  final String password;
  final UserRole role;
  final String? employeeId;

  Map<String, Object?> toJson() => {
    'id': id,
    'username': username,
    'password': password,
    'role': role.name,
    'employeeId': employeeId,
  };

  static AppUser fromJson(Map<String, Object?> json) {
    return AppUser(
      id: json['id'] as String,
      username: json['username'] as String,
      password: json['password'] as String,
      role: UserRole.values.byName(json['role'] as String),
      employeeId: json['employeeId'] as String?,
    );
  }
}

class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.username,
    required this.password,
  });

  final String id;
  final String name;
  final String username;
  final String password;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'username': username,
    'password': password,
  };

  static Employee fromJson(Map<String, Object?> json) {
    return Employee(
      id: json['id'] as String,
      name: json['name'] as String,
      username: json['username'] as String,
      password: json['password'] as String,
    );
  }
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.stockQty,
  });

  final String id;
  final String name;
  final String unit;
  final int stockQty;

  Product copyWith({String? name, String? unit, int? stockQty}) {
    return Product(
      id: id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      stockQty: stockQty ?? this.stockQty,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    'stockQty': stockQty,
  };

  static Product fromJson(Map<String, Object?> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      unit: json['unit'] as String,
      stockQty: json['stockQty'] as int,
    );
  }
}

class Order {
  const Order({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.shopName,
    required this.status,
    this.employeeId,
    required this.createdAtMs,
  });

  final String id;
  final String productId;
  final int quantity;
  final String shopName;
  final OrderStatus status;
  final String? employeeId;
  final int createdAtMs;

  Order copyWith({
    String? productId,
    int? quantity,
    String? shopName,
    OrderStatus? status,
    String? employeeId,
    bool clearEmployeeId = false,
  }) {
    return Order(
      id: id,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      shopName: shopName ?? this.shopName,
      status: status ?? this.status,
      employeeId: clearEmployeeId ? null : (employeeId ?? this.employeeId),
      createdAtMs: createdAtMs,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'productId': productId,
    'quantity': quantity,
    'shopName': shopName,
    'status': status.name,
    'employeeId': employeeId,
    'createdAtMs': createdAtMs,
  };

  static Order fromJson(Map<String, Object?> json) {
    return Order(
      id: json['id'] as String,
      productId: json['productId'] as String,
      quantity: json['quantity'] as int,
      shopName: json['shopName'] as String,
      status: OrderStatus.values.byName(json['status'] as String),
      employeeId: json['employeeId'] as String?,
      createdAtMs: json['createdAtMs'] as int,
    );
  }
}

class PersistedData {
  const PersistedData({
    required this.products,
    required this.employees,
    required this.orders,
    required this.sessionUserId,
  });

  final List<Product> products;
  final List<Employee> employees;
  final List<Order> orders;
  final String? sessionUserId;

  Map<String, Object?> toJson() => {
    'products': products.map((e) => e.toJson()).toList(),
    'employees': employees.map((e) => e.toJson()).toList(),
    'orders': orders.map((e) => e.toJson()).toList(),
    'sessionUserId': sessionUserId,
  };

  static PersistedData fromJson(Map<String, Object?> json) {
    List<Map<String, Object?>> _asMapList(Object? v) {
      final raw = (v as List<dynamic>? ?? const <dynamic>[]);
      return raw
          .whereType<Map>()
          .map((m) => Map<String, Object?>.from(m as Map))
          .toList();
    }

    return PersistedData(
      products: _asMapList(json['products']).map(Product.fromJson).toList(),
      employees: _asMapList(json['employees']).map(Employee.fromJson).toList(),
      orders: _asMapList(json['orders']).map(Order.fromJson).toList(),
      sessionUserId: json['sessionUserId'] as String?,
    );
  }

  static PersistedData? tryDecode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return PersistedData.fromJson(Map<String, Object?>.from(decoded as Map));
  }

  String encode() => jsonEncode(toJson());
}
