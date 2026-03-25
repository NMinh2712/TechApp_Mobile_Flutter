import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/category.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/product.dart';

/// Provides an in-memory fallback store for web builds where SQLite is not configured.
class InMemoryStore {
  InMemoryStore() {
    _seedIfNeeded();
  }

  final Uuid _uuid = const Uuid();
  final List<Product> products = <Product>[];
  final List<AppUser> users = <AppUser>[];
  final List<OrderRecord> orders = <OrderRecord>[];

  /// Seeds demo data so the admin application is usable before backend records exist.
  void _seedIfNeeded() {
    if (products.isNotEmpty || users.isNotEmpty || orders.isNotEmpty) {
      return;
    }

    final DateTime now = DateTime.now();
    final Category fashion = Category(
      id: 'cat-fashion',
      name: 'Fashion',
      description: 'Seed category for demo records.',
    );

    products.addAll(<Product>[
      Product(
        id: _uuid.v4(),
        name: 'Essential Hoodie',
        description: 'Comfort fit hoodie for daily wear.',
        price: 39.99,
        stock: 12,
        category: fashion,
        images: const <String>[],
        createdAt: now.subtract(const Duration(days: 9)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      Product(
        id: _uuid.v4(),
        name: 'Canvas Sneakers',
        description: 'Low-top sneakers with durable soles.',
        price: 59.50,
        stock: 4,
        category: fashion,
        images: const <String>[],
        createdAt: now.subtract(const Duration(days: 8)),
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      Product(
        id: _uuid.v4(),
        name: 'Travel Backpack',
        description: 'Water resistant backpack with multiple compartments.',
        price: 72.00,
        stock: 18,
        category: const Category(
          id: 'cat-accessories',
          name: 'Accessories',
          description: 'Bags, hats and accessory goods.',
        ),
        images: const <String>[],
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now,
      ),
    ]);

    users.addAll(<AppUser>[
      AppUser(
        id: _uuid.v4(),
        name: 'Nguyen Minh Anh',
        email: 'minh.anh@example.com',
        phone: '+84 912 345 678',
        latitude: 10.7769,
        longitude: 106.7009,
        orderCount: 2,
        lastActiveAt: now.subtract(const Duration(hours: 2)),
        createdAt: now.subtract(const Duration(days: 12)),
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      AppUser(
        id: _uuid.v4(),
        name: 'Tran Hoang Long',
        email: 'hoang.long@example.com',
        phone: '+84 933 222 111',
        latitude: 21.0278,
        longitude: 105.8342,
        orderCount: 1,
        lastActiveAt: now.subtract(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 15)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ]);

    orders.addAll(<OrderRecord>[
      OrderRecord(
        id: _uuid.v4(),
        userId: users.first.id,
        productId: products.first.id,
        quantity: 2,
        status: OrderStatus.pending,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
      OrderRecord(
        id: _uuid.v4(),
        userId: users.last.id,
        productId: products[1].id,
        quantity: 1,
        status: OrderStatus.confirmed,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ]);
  }
}
