import 'package:flutter/material.dart';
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

    final rows = await _db.rawQuery(
      'SELECT * FROM users WHERE LOWER(email) = ? AND password = ?',
      [emailTrim, passwordTrim],
    );

    if (rows.isNotEmpty) {
      _user = User.fromMap(rows.first);
      notifyListeners();
      return true;
    }

    // extra debug check - distinguish not found vs wrong password
    final emailRows = await _db.rawQuery(
      'SELECT * FROM users WHERE LOWER(email) = ?',
      [emailTrim],
    );
    if (emailRows.isNotEmpty) {
      throw Exception('Wrong password');
    }
    throw Exception('Email not registered');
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
      phone: user.phone,
      address: user.address,
    );
    await _db.update('users', updatedUser.toMap(), user.id!);
    return true;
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
    if (_currentUserId != null) await load(_currentUserId!);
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

  /// Send a message and create a notification for the receiver
  Future<void> sendMessage(
    ChatMessage msg,
    NotificationProvider notifProvider,
  ) async {
    await _db.insert('chat_messages', msg.toMap());

    // Create notification for receiver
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
    // Auto-reload if we know the userId
    await load(notification.userId);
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
