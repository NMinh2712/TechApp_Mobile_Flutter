import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    String path;
    if (kIsWeb) {
      path = 'prm_local_app.db';
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, 'prm_local_app.db');
    }
    return await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        role TEXT NOT NULL,
        is_banned INTEGER NOT NULL DEFAULT 0,
        history_orders TEXT NOT NULL DEFAULT '[]'
      );
    ''');

    await db.execute('''
      CREATE TABLE categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        imagePath TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE cart_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        productId INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        FOREIGN KEY(userId) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(productId) REFERENCES products(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE tags(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        categoryId INTEGER NOT NULL,
        stock INTEGER NOT NULL,
        description TEXT,
        imagePath TEXT,
        FOREIGN KEY(categoryId) REFERENCES categories(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE inventories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId INTEGER NOT NULL,
        warehouseId TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        FOREIGN KEY(productId) REFERENCES products(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE orders(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        total REAL NOT NULL,
        status TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY(userId) REFERENCES users(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE order_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        orderId INTEGER NOT NULL,
        productId INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        price REAL NOT NULL,
        FOREIGN KEY(orderId) REFERENCES orders(id) ON DELETE CASCADE,
        FOREIGN KEY(productId) REFERENCES products(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE stock_movements(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        productId INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        date TEXT NOT NULL,
        staffId INTEGER NOT NULL,
        FOREIGN KEY(productId) REFERENCES products(id),
        FOREIGN KEY(staffId) REFERENCES users(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE chat_messages(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        senderId INTEGER NOT NULL,
        receiverId INTEGER NOT NULL,
        message TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        isRead INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(senderId) REFERENCES users(id),
        FOREIGN KEY(receiverId) REFERENCES users(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE notifications(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        type TEXT NOT NULL,
        relatedId INTEGER,
        createdAt TEXT NOT NULL,
        isRead INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(userId) REFERENCES users(id)
      );
    ''');

    await db.execute('''
      CREATE TABLE password_reset_requests(
        email TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        expires_at TEXT NOT NULL,
        failed_attempts INTEGER NOT NULL DEFAULT 0,
        blocked_until TEXT,
        verified INTEGER NOT NULL DEFAULT 0,
        requested_at TEXT NOT NULL
      );
    ''');

    await _seedData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute(
          "ALTER TABLE users ADD COLUMN history_orders TEXT NOT NULL DEFAULT '[]'",
        );
      } catch (_) {}
    }
    if (oldVersion < 3) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS chat_messages(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            senderId INTEGER NOT NULL,
            receiverId INTEGER NOT NULL,
            message TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            isRead INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY(senderId) REFERENCES users(id),
            FOREIGN KEY(receiverId) REFERENCES users(id)
          );
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS notifications(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            userId INTEGER NOT NULL,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            type TEXT NOT NULL,
            relatedId INTEGER,
            createdAt TEXT NOT NULL,
            isRead INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY(userId) REFERENCES users(id)
          );
        ''');
      } catch (_) {}
    }
    if (oldVersion < 4) {
      try {
        await db.execute(
          'ALTER TABLE users ADD COLUMN is_banned INTEGER NOT NULL DEFAULT 0',
        );
      } catch (_) {}
      try {
        await db.rawUpdate(
          "UPDATE products SET imagePath = REPLACE(imagePath, 'assets/images/products/', 'assets/images/') WHERE imagePath LIKE 'assets/images/products/%'",
        );
        await db.rawUpdate(
          "UPDATE categories SET imagePath = REPLACE(imagePath, 'assets/images/products/', 'assets/images/') WHERE imagePath LIKE 'assets/images/products/%'",
        );
      } catch (_) {}
    }
    if (oldVersion < 5) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS password_reset_requests(
            email TEXT PRIMARY KEY,
            code TEXT NOT NULL,
            expires_at TEXT NOT NULL,
            failed_attempts INTEGER NOT NULL DEFAULT 0,
            blocked_until TEXT,
            verified INTEGER NOT NULL DEFAULT 0,
            requested_at TEXT NOT NULL
          );
        ''');
      } catch (_) {}
    }
  }

  Future<void> _seedData(DatabaseExecutor executor) async {
    // Users (2 staff, 1 admin, 3 customer)
    await executor.insert('users', {
      'name': 'Admin Demo',
      'email': 'admin@demo.com',
      'password': 'admin123',
      'phone': '0900000000',
      'address': '123 Admin Street',
      'role': 'admin',
      'is_banned': 0,
    });
    await executor.insert('users', {
      'name': 'Staff One',
      'email': 'staff1@demo.com',
      'password': 'staff123',
      'phone': '0900000001',
      'address': '456 Staff Road',
      'role': 'staff',
      'is_banned': 0,
    });
    await executor.insert('users', {
      'name': 'Staff Two',
      'email': 'staff2@demo.com',
      'password': 'staff123',
      'phone': '0900000002',
      'address': '789 Staff Lane',
      'role': 'staff',
      'is_banned': 0,
    });
    await executor.insert('users', {
      'name': 'Customer One',
      'email': 'customer1@demo.com',
      'password': 'customer123',
      'phone': '0900000003',
      'address': '321 Customer Blvd',
      'role': 'customer',
      'is_banned': 0,
    });
    await executor.insert('users', {
      'name': 'Customer Two',
      'email': 'customer2@demo.com',
      'password': 'customer123',
      'phone': '0900000004',
      'address': '654 Customer Ave',
      'role': 'customer',
      'is_banned': 0,
    });
    await executor.insert('users', {
      'name': 'Customer Three',
      'email': 'customer3@demo.com',
      'password': 'customer123',
      'phone': '0900000005',
      'address': '987 Customer Rd',
      'role': 'customer',
      'is_banned': 0,
    });

    // Categories
    final categories = [
      {
        'name': 'Smartphones',
        'description': 'Mobile devices',
        'imagePath': 'assets/images/iphone14.png',
      },
      {
        'name': 'Laptops',
        'description': 'Portable computers',
        'imagePath': 'assets/images/macbook_pro.png',
      },
      {
        'name': 'Headphones',
        'description': 'Audio devices',
        'imagePath': 'assets/images/sony_wh1000xm5.png',
      },
      {
        'name': 'Accessories',
        'description': 'Gadgets and peripherals',
        'imagePath': 'assets/images/anker_powerbank.png',
      },
      {
        'name': 'Gaming',
        'description': 'Gaming hardware',
        'imagePath': 'assets/images/ps5.png',
      },
    ];
    for (var category in categories) {
      await executor.insert('categories', category);
    }

    // Tags kept for admin style
    await executor.insert('tags', {'name': 'Fast-Moving', 'color': '#e57373'});
    await executor.insert('tags', {'name': 'Low-Stock', 'color': '#ffb300'});
    await executor.insert('tags', {'name': 'New', 'color': '#4fc3f7'});

    // Products (20 tech items)
    final products = [
      {
        'name': 'iPhone 14 Pro',
        'price': 999.0,
        'categoryId': 1,
        'stock': 10,
        'description': 'Apple smartphone',
        'imagePath': 'assets/images/iphone14.png',
      },
      {
        'name': 'Samsung Galaxy S23',
        'price': 899.0,
        'categoryId': 1,
        'stock': 15,
        'description': 'Samsung flagship smartphone',
        'imagePath': 'assets/images/galaxy_s23.png',
      },
      {
        'name': 'Google Pixel 8',
        'price': 799.0,
        'categoryId': 1,
        'stock': 12,
        'description': 'Google smartphone',
        'imagePath': 'assets/images/pixel8.png',
      },
      {
        'name': 'MacBook Pro 16',
        'price': 2399.0,
        'categoryId': 2,
        'stock': 5,
        'description': 'Apple professional laptop',
        'imagePath': 'assets/images/macbook_pro.png',
      },
      {
        'name': 'Dell XPS 13',
        'price': 1299.0,
        'categoryId': 2,
        'stock': 8,
        'description': 'Dell ultraportable laptop',
        'imagePath': 'assets/images/dell_xps.png',
      },
      {
        'name': 'HP Spectre x360',
        'price': 1199.0,
        'categoryId': 2,
        'stock': 9,
        'description': 'Convertible laptop',
        'imagePath': 'assets/images/hp_spectre.png',
      },
      {
        'name': 'Sony WH-1000XM5',
        'price': 399.0,
        'categoryId': 3,
        'stock': 20,
        'description': 'Noise cancelling headphones',
        'imagePath': 'assets/images/sony_wh1000xm5.png',
      },
      {
        'name': 'AirPods Pro',
        'price': 249.0,
        'categoryId': 3,
        'stock': 25,
        'description': 'Apple wireless earbuds',
        'imagePath': 'assets/images/airpods_pro.png',
      },
      {
        'name': 'Bose QuietComfort 45',
        'price': 329.0,
        'categoryId': 3,
        'stock': 18,
        'description': 'Bose premium headphones',
        'imagePath': 'assets/images/bose_qc45.png',
      },
      {
        'name': 'Logitech MX Master 3',
        'price': 99.0,
        'categoryId': 4,
        'stock': 30,
        'description': 'Wireless mouse',
        'imagePath': 'assets/images/logitech_mx_master_3.png',
      },
      {
        'name': 'Razer BlackWidow V4',
        'price': 169.0,
        'categoryId': 4,
        'stock': 22,
        'description': 'Mechanical keyboard',
        'imagePath': 'assets/images/razer_blackwidow.png',
      },
      {
        'name': 'Anker Power Bank 20k',
        'price': 49.0,
        'categoryId': 4,
        'stock': 40,
        'description': 'Portable charger',
        'imagePath': 'assets/images/anker_powerbank.png',
      },
      {
        'name': 'USB-C 3.1 Cable',
        'price': 12.0,
        'categoryId': 4,
        'stock': 65,
        'description': 'Fast charging cable',
        'imagePath': 'assets/images/usb_c_cable.png',
      },
      {
        'name': 'Nintendo Switch OLED',
        'price': 349.0,
        'categoryId': 5,
        'stock': 10,
        'description': 'Gaming console',
        'imagePath': 'assets/images/switch_oled.png',
      },
      {
        'name': 'PlayStation 5',
        'price': 499.0,
        'categoryId': 5,
        'stock': 7,
        'description': 'Sony gaming console',
        'imagePath': 'assets/images/ps5.png',
      },
      {
        'name': 'Xbox Series X',
        'price': 499.0,
        'categoryId': 5,
        'stock': 8,
        'description': 'Microsoft gaming console',
        'imagePath': 'assets/images/xbox_series_x.png',
      },
      {
        'name': 'Logitech G435 Lightspeed',
        'price': 79.0,
        'categoryId': 5,
        'stock': 14,
        'description': 'Wireless gaming headset',
        'imagePath': 'assets/images/logitech_g435.png',
      },
      {
        'name': 'Samsung T7 SSD 1TB',
        'price': 129.0,
        'categoryId': 4,
        'stock': 27,
        'description': 'Portable SSD storage',
        'imagePath': 'assets/images/samsung_t7.png',
      },
      {
        'name': 'Amazon Echo Dot',
        'price': 49.0,
        'categoryId': 4,
        'stock': 32,
        'description': 'Smart speaker',
        'imagePath': 'assets/images/echo_dot.png',
      },
      {
        'name': 'Google Nest Hub',
        'price': 99.0,
        'categoryId': 4,
        'stock': 28,
        'description': 'Smart home display',
        'imagePath': 'assets/images/nest_hub.png',
      },
    ];

    for (final product in products) {
      await executor.insert('products', product);
    }

    // Inventories (mirror product stock)
    for (var i = 1; i <= products.length; i++) {
      await executor.insert('inventories', {
        'productId': i,
        'warehouseId': 'WH-1',
        'quantity': products[i - 1]['stock'],
      });
    }
  }

  /// Clears local SQLite data and re-seeds demo content.
  ///
  /// Useful when the app has inconsistent local state ("crack") while
  /// iterating on the schema/UI.
  Future<void> resetLocalSeedData() async {
    final dbClient = await database;
    await dbClient.transaction((txn) async {
      // Delete child rows first to satisfy foreign keys.
      await txn.delete('cart_items');
      await txn.delete('order_items');
      await txn.delete('orders');
      await txn.delete('stock_movements');

      await txn.delete('inventories');
      await txn.delete('products');
      await txn.delete('categories');
      await txn.delete('tags');
      await txn.delete('password_reset_requests');
      await txn.delete('users');

      await _seedData(txn);
    });
  }

  Future<int> insert(String table, Map<String, dynamic> values) async {
    final dbClient = await database;
    return await dbClient.insert(table, values);
  }

  Future<int> update(String table, Map<String, dynamic> values, int id) async {
    final dbClient = await database;
    return await dbClient.update(
      table,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(String table, int id) async {
    final dbClient = await database;
    return await dbClient.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> queryAll(
    String table, {
    String? orderBy,
  }) async {
    final dbClient = await database;
    return await dbClient.query(table, orderBy: orderBy);
  }

  Future<List<Map<String, dynamic>>> rawQuery(
    String sql, [
    List<Object?>? args,
  ]) async {
    final dbClient = await database;
    return await dbClient.rawQuery(sql, args);
  }

  Future<Map<String, dynamic>?> getById(String table, int id) async {
    final dbClient = await database;
    final rows = await dbClient.query(table, where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<void> transaction(
    Future<void> Function(Transaction txn) action,
  ) async {
    final dbClient = await database;
    await dbClient.transaction(action);
  }
}
