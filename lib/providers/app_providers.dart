import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:project_prm/config/app_env.dart';
import 'package:project_prm/database/database_helper.dart';
import 'package:project_prm/models/models.dart';

class LoadingNotifier extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  User? _user;

  User? get user => _user;
  bool get isAuthenticated => _user != null;

  Future<bool> login(String email, String password) async {
    final emailTrim = email.trim().toLowerCase();
    final passwordTrim = password.trim();

    final emailRows = await _db.rawQuery(
      'SELECT * FROM users WHERE LOWER(email) = ?',
      [emailTrim],
    );

    if (emailRows.isEmpty) {
      throw Exception('Email not registered');
    }

    final foundUser = User.fromMap(emailRows.first);
    if (foundUser.isBanned) {
      throw Exception('account has been banned');
    }

    final rows = await _db.rawQuery(
      'SELECT * FROM users WHERE LOWER(email) = ? AND password = ?',
      [emailTrim, passwordTrim],
    );

    if (rows.isNotEmpty) {
      _user = User.fromMap(rows.first);
      notifyListeners();
      return true;
    }

    throw Exception('Wrong password');
  }

  Future<bool> register(User user) async {
    final existing = await _db.rawQuery('SELECT * FROM users WHERE email = ?', [
      user.email,
    ]);
    if (existing.isNotEmpty) return false;
    await _db.insert('users', user.toMap());
    return true;
  }

  Future<bool> resetPassword(String email, String newPassword) async {
    final users = await _db.rawQuery('SELECT * FROM users WHERE email = ?', [
      email,
    ]);
    if (users.isEmpty) return false;
    final userData = users.first;
    final user = User.fromMap(userData);
    final updatedUser = User(
      id: user.id,
      name: user.name,
      email: user.email,
      password: newPassword,
      role: user.role,
      isBanned: user.isBanned,
      phone: user.phone,
      address: user.address,
      historyOrders: user.historyOrders,
    );
    await _db.update('users', updatedUser.toMap(), user.id!);
    return true;
  }

  Future<void> sendPasswordResetCode(String email) async {
    final emailTrim = email.trim().toLowerCase();
    final users = await _db.rawQuery(
      'SELECT * FROM users WHERE LOWER(email) = ?',
      [emailTrim],
    );
    if (users.isEmpty) {
      throw Exception('Email not found');
    }

    final now = DateTime.now();
    final existingRows = await _db.rawQuery(
      'SELECT * FROM password_reset_requests WHERE LOWER(email) = ?',
      [emailTrim],
    );
    if (existingRows.isNotEmpty) {
      final blockedUntilRaw = existingRows.first['blocked_until'] as String?;
      if (blockedUntilRaw != null && blockedUntilRaw.isNotEmpty) {
        final blockedUntil = DateTime.tryParse(blockedUntilRaw);
        if (blockedUntil != null && blockedUntil.isAfter(now)) {
          final remaining = blockedUntil.difference(now).inSeconds;
          throw Exception(
            'Please wait $remaining seconds before requesting a new code',
          );
        }
      }
    }

    final code = (100000 + (now.millisecondsSinceEpoch % 900000)).toString();
    final expiresAt = now.add(const Duration(minutes: 10));

    if (existingRows.isEmpty) {
      await _db.insert('password_reset_requests', {
        'email': emailTrim,
        'code': code,
        'expires_at': expiresAt.toIso8601String(),
        'failed_attempts': 0,
        'blocked_until': null,
        'verified': 0,
        'requested_at': now.toIso8601String(),
      });
    } else {
      final dbClient = await _db.database;
      await dbClient.update(
        'password_reset_requests',
        {
          'code': code,
          'expires_at': expiresAt.toIso8601String(),
          'failed_attempts': 0,
          'blocked_until': null,
          'verified': 0,
          'requested_at': now.toIso8601String(),
        },
        where: 'LOWER(email) = ?',
        whereArgs: [emailTrim],
      );
    }

    await _deliverResetCodeEmail(emailTrim, code);
  }

  Future<void> _deliverResetCodeEmail(String email, String code) async {
    if (!AppEnv.hasResetMailApi) {
      debugPrint('Password reset code for $email: $code');
      return;
    }
    final uri = _resolveResetMailApiUri();
    debugPrint('Sending password reset code for $email via $uri');

    late final http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'code': code}),
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw Exception(
        'Timed out while connecting to the verification email service',
      );
    } catch (error) {
      throw Exception('Unable to reach the verification email service: $error');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      debugPrint(
        'Reset mail API failed (${response.statusCode}): ${response.body}',
      );
      throw Exception('Unable to send verification email');
    }

    debugPrint('Reset mail API succeeded (${response.statusCode}) for $email');
  }

  Uri _resolveResetMailApiUri() {
    final rawUrl = AppEnv.resetMailApiUrl.trim();
    final parsedUri = Uri.parse(rawUrl);

    var normalizedUri = parsedUri;
    final normalizedPath = parsedUri.path.trim();
    if (normalizedPath.isEmpty || normalizedPath == '/') {
      normalizedUri = parsedUri.replace(path: '/send-reset-code');
    }

    final isAndroidEmulator =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final isLoopbackHost =
        normalizedUri.host == 'localhost' || normalizedUri.host == '127.0.0.1';
    if (isAndroidEmulator && isLoopbackHost) {
      normalizedUri = normalizedUri.replace(host: '10.0.2.2');
    }

    return normalizedUri;
  }

  Future<void> verifyPasswordResetCode(String email, String code) async {
    final emailTrim = email.trim().toLowerCase();
    final codeTrim = code.trim();
    final rows = await _db.rawQuery(
      'SELECT * FROM password_reset_requests WHERE LOWER(email) = ?',
      [emailTrim],
    );
    if (rows.isEmpty) {
      throw Exception('Please request a new verification code');
    }

    final row = rows.first;
    final now = DateTime.now();
    final blockedUntilRaw = row['blocked_until'] as String?;
    if (blockedUntilRaw != null && blockedUntilRaw.isNotEmpty) {
      final blockedUntil = DateTime.tryParse(blockedUntilRaw);
      if (blockedUntil != null && blockedUntil.isAfter(now)) {
        throw Exception(
          'Too many incorrect attempts. Please wait ${blockedUntil.difference(now).inMinutes + 1} minutes before requesting a new code',
        );
      }
    }

    final expiresAt = DateTime.parse(row['expires_at'] as String);
    if (expiresAt.isBefore(now)) {
      throw Exception('Verification code has expired');
    }

    final dbClient = await _db.database;
    final storedCode = row['code'] as String;
    final failedAttempts = (row['failed_attempts'] as num?)?.toInt() ?? 0;
    if (storedCode != codeTrim) {
      final nextAttempts = failedAttempts + 1;
      if (nextAttempts >= 5) {
        final blockedUntil = now.add(const Duration(minutes: 5));
        await dbClient.update(
          'password_reset_requests',
          {
            'failed_attempts': nextAttempts,
            'blocked_until': blockedUntil.toIso8601String(),
            'verified': 0,
          },
          where: 'LOWER(email) = ?',
          whereArgs: [emailTrim],
        );
        throw Exception(
          'Too many incorrect attempts. Please wait 5 minutes before requesting a new code',
        );
      }

      await dbClient.update(
        'password_reset_requests',
        {'failed_attempts': nextAttempts, 'verified': 0},
        where: 'LOWER(email) = ?',
        whereArgs: [emailTrim],
      );
      throw Exception('Incorrect verification code');
    }

    await dbClient.update(
      'password_reset_requests',
      {'verified': 1, 'failed_attempts': 0, 'blocked_until': null},
      where: 'LOWER(email) = ?',
      whereArgs: [emailTrim],
    );
  }

  Future<void> resetPasswordWithCode(String email, String newPassword) async {
    final emailTrim = email.trim().toLowerCase();
    final rows = await _db.rawQuery(
      'SELECT * FROM password_reset_requests WHERE LOWER(email) = ?',
      [emailTrim],
    );
    if (rows.isEmpty) {
      throw Exception('Please request a new verification code');
    }

    final row = rows.first;
    final verified = ((row['verified'] as num?)?.toInt() ?? 0) == 1;
    if (!verified) {
      throw Exception('Please verify the code first');
    }

    final expiresAt = DateTime.parse(row['expires_at'] as String);
    if (expiresAt.isBefore(DateTime.now())) {
      throw Exception('Verification code has expired');
    }

    final success = await resetPassword(emailTrim, newPassword);
    if (!success) {
      throw Exception('Email not found');
    }

    final dbClient = await _db.database;
    await dbClient.delete(
      'password_reset_requests',
      where: 'LOWER(email) = ?',
      whereArgs: [emailTrim],
    );
  }

  Future<Duration?> getPasswordResetBlockRemaining(String email) async {
    final emailTrim = email.trim().toLowerCase();
    final rows = await _db.rawQuery(
      'SELECT blocked_until FROM password_reset_requests WHERE LOWER(email) = ?',
      [emailTrim],
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['blocked_until'] as String?;
    if (raw == null || raw.isEmpty) return null;
    final blockedUntil = DateTime.tryParse(raw);
    if (blockedUntil == null || blockedUntil.isBefore(DateTime.now())) {
      return null;
    }
    return blockedUntil.difference(DateTime.now());
  }

  void logout() {
    _user = null;
    notifyListeners();
  }
}

class CartProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  List<CartItem> items = [];

  Future<void> load(int userId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM cart_items WHERE userId = ?',
      [userId],
    );
    items = rows.map((e) => CartItem.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> addItem(int userId, int productId, int qty) async {
    final existing = items.firstWhere(
      (item) => item.productId == productId,
      orElse: () => CartItem(userId: userId, productId: 0, quantity: 0),
    );
    if (existing.id != null && existing.productId == productId) {
      final updated = CartItem(
        id: existing.id,
        userId: userId,
        productId: productId,
        quantity: existing.quantity + qty,
      );
      await _db.update('cart_items', updated.toMap(), existing.id!);
    } else {
      final item = CartItem(
        userId: userId,
        productId: productId,
        quantity: qty,
      );
      await _db.insert('cart_items', item.toMap());
    }
    await load(userId);
  }

  Future<void> updateItem(int userId, int productId, int qty) async {
    final existing = items.firstWhere(
      (item) => item.productId == productId,
      orElse: () => CartItem(userId: userId, productId: 0, quantity: 0),
    );
    if (existing.id != null) {
      if (qty <= 0) {
        await deleteItem(existing.id!);
      } else {
        final updated = CartItem(
          id: existing.id,
          userId: userId,
          productId: productId,
          quantity: qty,
        );
        await _db.update('cart_items', updated.toMap(), existing.id!);
      }
      await load(userId);
    }
  }

  Future<void> deleteItem(int id) async {
    await _db.delete('cart_items', id);
    await load(_currentUserId);
  }

  Future<void> clearCart(int userId) async {
    await _db.rawQuery('DELETE FROM cart_items WHERE userId = ?', [userId]);
    await load(userId);
  }

  int _currentUserId = 0;

  set currentUserId(int id) {
    _currentUserId = id;
    load(id);
  }

  double total(ProductProvider productProvider) {
    var sum = 0.0;
    for (final cartItem in items) {
      final prod = productProvider.items.whereType<Product>().firstWhere(
        (p) => p.id == cartItem.productId,
        orElse: () => Product(
          id: 0,
          name: 'Unknown',
          price: 0.0,
          categoryId: 0,
          stock: 0,
        ),
      );
      sum += prod.price * cartItem.quantity;
    }
    return sum;
  }
}

abstract class BaseProvider<T> extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  List<T> items = [];

  String tableName();

  Future<void> load();

  Future<void> delete(int id) async {
    await _db.delete(tableName(), id);
    await load();
    notifyListeners();
  }
}

class UserProvider extends BaseProvider<User> {
  @override
  String tableName() => 'users';

  @override
  Future<void> load() async {
    final rows = await _db.queryAll('users', orderBy: 'id DESC');
    items = rows.map((e) => User.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(User user) async {
    await _db.insert('users', user.toMap());
    await load();
  }

  Future<void> update(User user) async {
    if (user.id == null) return;
    await _db.update('users', user.toMap(), user.id!);
    await load();
  }

  Future<void> setBanned(User user, bool isBanned) async {
    if (user.id == null) return;
    final updated = User(
      id: user.id,
      name: user.name,
      email: user.email,
      password: user.password,
      role: user.role,
      isBanned: isBanned,
      phone: user.phone,
      address: user.address,
      historyOrders: user.historyOrders,
    );
    await _db.update('users', updated.toMap(), user.id!);
    await load();
  }
}

class CategoryProvider extends BaseProvider<Category> {
  @override
  String tableName() => 'categories';

  @override
  Future<void> load() async {
    final rows = await _db.queryAll('categories', orderBy: 'name ASC');
    items = rows.map((e) => Category.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(Category item) async {
    await _db.insert('categories', item.toMap());
    await load();
  }

  Future<void> update(Category item) async {
    if (item.id == null) return;
    await _db.update('categories', item.toMap(), item.id!);
    await load();
  }
}

class ProductProvider extends BaseProvider<Product> {
  @override
  String tableName() => 'products';

  @override
  Future<void> load() async {
    final rows = await _db.queryAll('products', orderBy: 'name ASC');
    items = rows.map((e) => Product.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(Product item) async {
    await _db.insert('products', item.toMap());
    await load();
  }

  Future<void> update(Product item) async {
    if (item.id == null) return;
    await _db.update('products', item.toMap(), item.id!);
    await load();
  }

  Future<Product?> getById(int id) async {
    final row = await _db.getById('products', id);
    if (row == null) return null;
    return Product.fromMap(row);
  }

  Future<void> changeStock(int productId, int delta) async {
    final product = await getById(productId);
    if (product == null) return;
    final newStock = (product.stock + delta).clamp(0, 1 << 29);
    await _db.update(
      'products',
      product.copyWith(stock: newStock).toMap(),
      product.id!,
    );
    await load();
  }
}

class TagProvider extends BaseProvider<Tag> {
  @override
  String tableName() => 'tags';

  @override
  Future<void> load() async {
    final rows = await _db.queryAll('tags', orderBy: 'name ASC');
    items = rows.map((e) => Tag.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(Tag item) async {
    await _db.insert('tags', item.toMap());
    await load();
  }

  Future<void> update(Tag item) async {
    if (item.id == null) return;
    await _db.update('tags', item.toMap(), item.id!);
    await load();
  }
}

class InventoryProvider extends BaseProvider<Inventory> {
  @override
  String tableName() => 'inventories';

  @override
  Future<void> load() async {
    final rows = await _db.queryAll('inventories', orderBy: 'id DESC');
    items = rows.map((e) => Inventory.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(Inventory item) async {
    await _db.insert('inventories', item.toMap());
    await load();
  }

  Future<void> update(Inventory item) async {
    if (item.id == null) return;
    await _db.update('inventories', item.toMap(), item.id!);
    await load();
  }
}

class OrderProvider extends BaseProvider<Order> {
  @override
  String tableName() => 'orders';

  @override
  Future<void> load() async {
    final rows = await _db.queryAll('orders', orderBy: 'createdAt DESC');
    items = rows.map((e) => Order.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(Order item) async {
    await _db.insert('orders', item.toMap());
    await load();
  }

  Future<int> createOrder(
    Order order,
    List<OrderItem> orderItems,
    ProductProvider productProvider,
  ) async {
    int createdOrderId = 0;
    await _db.transaction((txn) async {
      final id = await txn.insert('orders', order.toMap());
      createdOrderId = id;
      for (final item in orderItems) {
        final orderItemMap = item.copyWith(orderId: id).toMap();
        await txn.insert('order_items', orderItemMap);
        // Update stock inside the same transaction to avoid nested DB operations/locks.
        // Only decrement if enough stock exists.
        final updatedCount = await txn.rawUpdate(
          'UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?',
          [item.quantity, item.productId, item.quantity],
        );
        if (updatedCount == 0) {
          throw Exception('Insufficient stock for productId=${item.productId}');
        }
      }
    });
    await load();
    return createdOrderId;
  }

  Future<List<OrderItem>> getOrderItems(int orderId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM order_items WHERE orderId = ?',
      [orderId],
    );
    return rows.map((e) => OrderItem.fromMap(e)).toList();
  }

  Future<List<Order>> getOrdersByUser(int userId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM orders WHERE userId = ? ORDER BY createdAt DESC',
      [userId],
    );
    return rows.map((e) => Order.fromMap(e)).toList();
  }

  Future<void> update(Order item) async {
    if (item.id == null) return;
    await _db.update('orders', item.toMap(), item.id!);
    await load();
  }
}

class StockMovementProvider extends BaseProvider<StockMovement> {
  @override
  String tableName() => 'stock_movements';

  @override
  Future<void> load() async {
    final rows = await _db.queryAll('stock_movements', orderBy: 'date DESC');
    items = rows.map((e) => StockMovement.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(
    StockMovement item,
    ProductProvider productProvider,
  ) async {
    await _db.transaction((txn) async {
      await txn.insert('stock_movements', item.toMap());
      final diff = (item.type == 'IN') ? item.quantity : -item.quantity;
      await productProvider.changeStock(item.productId, diff);
    });
    await load();
  }

  Future<void> update(StockMovement item) async {
    if (item.id == null) return;
    await _db.update('stock_movements', item.toMap(), item.id!);
    await load();
  }
}

class ChatProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => _messages;

  /// Load conversation between two users
  Future<void> loadConversation(int userId1, int userId2) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM chat_messages WHERE (senderId = ? AND receiverId = ?) OR (senderId = ? AND receiverId = ?) ORDER BY createdAt ASC',
      [userId1, userId2, userId2, userId1],
    );
    _messages = rows.map((e) => ChatMessage.fromMap(e)).toList();
    notifyListeners();
  }

  /// Send a message and create a notification for the receiver only
  Future<void> sendMessage(
    ChatMessage msg,
    NotificationProvider notifProvider,
  ) async {
    await _db.insert('chat_messages', msg.toMap());

    // Create notification for receiver (not sender)
    final senderRows = await _db.rawQuery(
      'SELECT name FROM users WHERE id = ?',
      [msg.senderId],
    );
    final senderName = senderRows.isNotEmpty
        ? senderRows.first['name'] as String
        : 'Someone';
    await notifProvider.create(
      AppNotification(
        userId: msg.receiverId,
        title: 'New message from $senderName',
        body: msg.message.length > 50
            ? '${msg.message.substring(0, 50)}...'
            : msg.message,
        type: 'chat',
        relatedId: msg.senderId,
        createdAt: DateTime.now(),
      ),
    );

    // Reload sender's notifications (not receiver's)
    await notifProvider.load(msg.senderId);
    await loadConversation(msg.senderId, msg.receiverId);
  }

  /// Mark all messages in a conversation as read for a user
  Future<void> markAsRead(int currentUserId, int otherUserId) async {
    final db = await _db.database;
    await db.rawUpdate(
      'UPDATE chat_messages SET isRead = 1 WHERE senderId = ? AND receiverId = ? AND isRead = 0',
      [otherUserId, currentUserId],
    );
    await loadConversation(currentUserId, otherUserId);
  }

  /// Get list of conversations (distinct users the current user has chatted with)
  Future<List<Map<String, dynamic>>> getConversations(int currentUserId) async {
    // Get distinct user IDs
    final rows = await _db.rawQuery(
      '''
      SELECT DISTINCT
        CASE WHEN senderId = ? THEN receiverId ELSE senderId END AS otherUserId
      FROM chat_messages
      WHERE senderId = ? OR receiverId = ?
    ''',
      [currentUserId, currentUserId, currentUserId],
    );

    final conversations = <Map<String, dynamic>>[];
    for (final row in rows) {
      final otherUserId = row['otherUserId'] as int;
      final userRow = await _db.getById('users', otherUserId);
      if (userRow == null) continue;

      // Get last message
      final lastMsgRows = await _db.rawQuery(
        'SELECT * FROM chat_messages WHERE (senderId = ? AND receiverId = ?) OR (senderId = ? AND receiverId = ?) ORDER BY createdAt DESC LIMIT 1',
        [currentUserId, otherUserId, otherUserId, currentUserId],
      );

      // Count unread
      final unreadRows = await _db.rawQuery(
        'SELECT COUNT(*) as cnt FROM chat_messages WHERE senderId = ? AND receiverId = ? AND isRead = 0',
        [otherUserId, currentUserId],
      );
      final unreadCount = unreadRows.isNotEmpty
          ? (unreadRows.first['cnt'] as int? ?? 0)
          : 0;

      conversations.add({
        'user': User.fromMap(userRow),
        'lastMessage': lastMsgRows.isNotEmpty
            ? ChatMessage.fromMap(lastMsgRows.first)
            : null,
        'unreadCount': unreadCount,
      });
    }

    // Sort by last message time (newest first)
    conversations.sort((a, b) {
      final aTime =
          (a['lastMessage'] as ChatMessage?)?.createdAt ?? DateTime(2000);
      final bTime =
          (b['lastMessage'] as ChatMessage?)?.createdAt ?? DateTime(2000);
      return bTime.compareTo(aTime);
    });

    return conversations;
  }

  /// Get users available to chat with (for admin/staff: all users; for customer: admin+staff only)
  Future<List<User>> getAvailableChatUsers(
    int currentUserId,
    String currentRole,
  ) async {
    List<Map<String, dynamic>> rows;
    if (currentRole.toLowerCase() == 'customer') {
      rows = await _db.rawQuery(
        "SELECT * FROM users WHERE id != ? AND (LOWER(role) = 'admin' OR LOWER(role) = 'staff') ORDER BY name ASC",
        [currentUserId],
      );
    } else {
      rows = await _db.rawQuery(
        'SELECT * FROM users WHERE id != ? ORDER BY name ASC',
        [currentUserId],
      );
    }
    return rows.map((e) => User.fromMap(e)).toList();
  }
}

class NotificationProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  List<AppNotification> _notifications = [];
  List<AppNotification> get notifications => _notifications;

  int get unreadCount => _notifications.where((n) => n.isRead == 0).length;

  Future<void> load(int userId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM notifications WHERE userId = ? ORDER BY createdAt DESC',
      [userId],
    );
    _notifications = rows.map((e) => AppNotification.fromMap(e)).toList();
    notifyListeners();
  }

  Future<void> create(AppNotification notification) async {
    await _db.insert('notifications', notification.toMap());
  }

  Future<void> markAsRead(int notificationId, int userId) async {
    final db = await _db.database;
    await db.rawUpdate('UPDATE notifications SET isRead = 1 WHERE id = ?', [
      notificationId,
    ]);
    await load(userId);
  }

  Future<void> markAllAsRead(int userId) async {
    final db = await _db.database;
    await db.rawUpdate(
      'UPDATE notifications SET isRead = 1 WHERE userId = ? AND isRead = 0',
      [userId],
    );
    await load(userId);
  }

  Future<void> delete(int notificationId, int userId) async {
    await _db.delete('notifications', notificationId);
    await load(userId);
  }
}
