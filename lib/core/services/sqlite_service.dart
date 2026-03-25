import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/category.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/product.dart';

/// Manages the local SQLite database used for offline mode and caching.
class SQLiteService {
  SQLiteService() {
    _configureDatabaseFactory();
  }

  static const String databaseName = 'project_prm_admin.db';
  final Uuid _uuid = const Uuid();
  Database? _database;

  /// Configures the sqflite database factory for the current platform.
  void _configureDatabaseFactory() {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  /// Returns an open database instance.
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _openDatabase();
    return _database!;
  }

  /// Opens the SQLite database and creates required tables on first launch.
  Future<Database> _openDatabase() async {
    final String databasePath = await getDatabasesPath();
    final String fullPath = path.join(databasePath, databaseName);
    return openDatabase(
      fullPath,
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE products (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            description TEXT NOT NULL,
            price REAL NOT NULL,
            stock INTEGER NOT NULL,
            categoryId TEXT NOT NULL,
            categoryName TEXT NOT NULL,
            categoryDescription TEXT,
            images TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE users (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            phone TEXT NOT NULL,
            lat REAL NOT NULL,
            lon REAL NOT NULL,
            orderCount INTEGER NOT NULL,
            lastActiveAt TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE orders (
            id TEXT PRIMARY KEY,
            userId TEXT NOT NULL,
            productId TEXT NOT NULL,
            quantity INTEGER NOT NULL,
            status TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');
      },
      onOpen: (Database db) async {
        await _seedIfEmpty(db);
      },
    );
  }

  /// Seeds local sample records to make the admin app usable before a backend is configured.
  Future<void> _seedIfEmpty(Database db) async {
    final List<Map<String, Object?>> existing = await db.query(
      'products',
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return;
    }

    final Category category = Category(
      id: 'cat-fashion',
      name: 'Fashion',
      description: 'Seed category for demo records.',
    );
    final DateTime now = DateTime.now();

    final List<Product> products = <Product>[
      Product(
        id: _uuid.v4(),
        name: 'Essential Hoodie',
        description: 'Comfort fit hoodie for daily wear.',
        price: 39.99,
        stock: 12,
        category: category,
        images: <String>[],
        createdAt: now.subtract(const Duration(days: 9)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      Product(
        id: _uuid.v4(),
        name: 'Canvas Sneakers',
        description: 'Low-top sneakers with durable soles.',
        price: 59.50,
        stock: 4,
        category: category,
        images: <String>[],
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
        images: <String>[],
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now,
      ),
    ];

    final List<AppUser> users = <AppUser>[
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
    ];

    final List<OrderRecord> orders = <OrderRecord>[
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
    ];

    for (final Product product in products) {
      await db.insert('products', productToDbMap(product));
    }
    for (final AppUser user in users) {
      await db.insert('users', user.toMap());
    }
    for (final OrderRecord order in orders) {
      await db.insert('orders', order.toMap());
    }
  }

  /// Converts a product into the flattened storage shape used in SQLite.
  Map<String, Object?> productToDbMap(Product product) {
    return <String, Object?>{
      'id': product.id,
      'name': product.name,
      'description': product.description,
      'price': product.price,
      'stock': product.stock,
      'categoryId': product.category.id,
      'categoryName': product.category.name,
      'categoryDescription': product.category.description,
      'images': jsonEncode(product.images),
      'createdAt': product.createdAt.toIso8601String(),
      'updatedAt': product.updatedAt.toIso8601String(),
    };
  }

  /// Builds a product model from the flattened SQLite row.
  Product productFromDbMap(Map<String, Object?> map) {
    return Product(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num? ?? 0).toDouble(),
      stock: map['stock'] as int? ?? 0,
      category: Category(
        id: map['categoryId'] as String? ?? '',
        name: map['categoryName'] as String? ?? '',
        description: map['categoryDescription'] as String?,
      ),
      images: (jsonDecode(map['images'] as String? ?? '[]') as List<dynamic>)
          .map((dynamic item) => item.toString())
          .toList(),
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
