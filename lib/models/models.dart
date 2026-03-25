import 'dart:convert';

class User {
  final int? id;
  final String name;
  final String email;
  final String password;
  final String role;
  final bool isBanned;
  final String? phone;
  final String? address;
  final List<int> historyOrders;

  User({
    this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
    this.isBanned = false,
    this.phone,
    this.address,
    this.historyOrders = const [],
  });

  factory User.fromMap(Map<String, dynamic> map) => User(
    id: map['id'] as int?,
    name: map['name'] as String,
    email: map['email'] as String,
    password: map['password'] as String,
    role: map['role'] as String,
    isBanned: ((map['is_banned'] as num?)?.toInt() ?? 0) == 1,
    phone: map['phone'] as String?,
    address: map['address'] as String?,
    historyOrders: () {
      final raw = map['history_orders'];
      if (raw == null) return const <int>[];
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => (e as num).toInt()).toList();
          }
        } catch (_) {
          // ignore malformed json
        }
      }
      return const <int>[];
    }(),
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'email': email,
    'password': password,
    'role': role,
    'is_banned': isBanned ? 1 : 0,
    'phone': phone,
    'address': address,
    'history_orders': jsonEncode(historyOrders),
  };
}

String? _normalizeAssetPath(String? rawPath) {
  if (rawPath == null || rawPath.trim().isEmpty) return rawPath;
  final trimmed = rawPath.trim().replaceAll('\\', '/');
  if (trimmed.startsWith('assets/images/products/')) {
    return trimmed.replaceFirst('assets/images/products/', 'assets/images/');
  }
  if (!trimmed.contains('/') && trimmed.contains('.')) {
    return 'assets/images/$trimmed';
  }
  return trimmed;
}

class Category {
  final int? id;
  final String name;
  final String? description;
  final String? imagePath;

  Category({this.id, required this.name, this.description, this.imagePath});

  factory Category.fromMap(Map<String, dynamic> map) => Category(
    id: map['id'] as int?,
    name: map['name'] as String,
    description: map['description'] as String?,
    imagePath: _normalizeAssetPath(map['imagePath'] as String?),
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'description': description,
    'imagePath': imagePath,
  };
}

class Product {
  final int? id;
  final String name;
  final double price;
  final int categoryId;
  final int stock;
  final String? description;
  final String? imagePath;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.categoryId,
    required this.stock,
    this.description,
    this.imagePath,
  });

  Product copyWith({
    int? id,
    String? name,
    double? price,
    int? categoryId,
    int? stock,
    String? description,
    String? imagePath,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      categoryId: categoryId ?? this.categoryId,
      stock: stock ?? this.stock,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  factory Product.fromMap(Map<String, dynamic> map) => Product(
    id: map['id'] as int?,
    name: map['name'] as String,
    price: (map['price'] as num).toDouble(),
    categoryId: map['categoryId'] as int,
    stock: map['stock'] as int,
    description: map['description'] as String?,
    imagePath: _normalizeAssetPath(map['imagePath'] as String?),
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'price': price,
    'categoryId': categoryId,
    'stock': stock,
    'description': description,
    'imagePath': imagePath,
  };
}

class Tag {
  final int? id;
  final String name;
  final String color;

  Tag({this.id, required this.name, required this.color});

  factory Tag.fromMap(Map<String, dynamic> map) => Tag(
    id: map['id'] as int?,
    name: map['name'] as String,
    color: map['color'] as String,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'color': color,
  };
}

class Inventory {
  final int? id;
  final int productId;
  final String warehouseId;
  final int quantity;

  Inventory({
    this.id,
    required this.productId,
    required this.warehouseId,
    required this.quantity,
  });

  factory Inventory.fromMap(Map<String, dynamic> map) => Inventory(
    id: map['id'] as int?,
    productId: map['productId'] as int,
    warehouseId: map['warehouseId'] as String,
    quantity: map['quantity'] as int,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'productId': productId,
    'warehouseId': warehouseId,
    'quantity': quantity,
  };
}

class OrderItem {
  final int? id;
  final int orderId;
  final int productId;
  final int quantity;
  final double price;

  OrderItem({
    this.id,
    required this.orderId,
    required this.productId,
    required this.quantity,
    required this.price,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
    id: map['id'] as int?,
    orderId: map['orderId'] as int,
    productId: map['productId'] as int,
    quantity: map['quantity'] as int,
    price: (map['price'] as num).toDouble(),
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'orderId': orderId,
    'productId': productId,
    'quantity': quantity,
    'price': price,
  };

  OrderItem copyWith({
    int? id,
    int? orderId,
    int? productId,
    int? quantity,
    double? price,
  }) {
    return OrderItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
    );
  }
}

class Order {
  final int? id;
  final int userId;
  final double total;
  final String status;
  final DateTime createdAt;

  Order({
    this.id,
    required this.userId,
    required this.total,
    required this.status,
    required this.createdAt,
  });

  factory Order.fromMap(Map<String, dynamic> map) => Order(
    id: map['id'] as int?,
    userId: map['userId'] as int,
    total: (map['total'] as num).toDouble(),
    status: map['status'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String),
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'userId': userId,
    'total': total,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
  };

  Order copyWith({
    int? id,
    int? userId,
    double? total,
    String? status,
    DateTime? createdAt,
  }) {
    return Order(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      total: total ?? this.total,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class CartItem {
  final int? id;
  final int userId;
  final int productId;
  final int quantity;

  CartItem({
    this.id,
    required this.userId,
    required this.productId,
    required this.quantity,
  });

  factory CartItem.fromMap(Map<String, dynamic> map) => CartItem(
    id: map['id'] as int?,
    userId: map['userId'] as int,
    productId: map['productId'] as int,
    quantity: map['quantity'] as int,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'userId': userId,
    'productId': productId,
    'quantity': quantity,
  };
}

class StockMovement {
  final int? id;
  final String type;
  final int productId;
  final int quantity;
  final DateTime date;
  final int staffId;

  StockMovement({
    this.id,
    required this.type,
    required this.productId,
    required this.quantity,
    required this.date,
    required this.staffId,
  });

  factory StockMovement.fromMap(Map<String, dynamic> map) => StockMovement(
    id: map['id'] as int?,
    type: map['type'] as String,
    productId: map['productId'] as int,
    quantity: map['quantity'] as int,
    date: DateTime.parse(map['date'] as String),
    staffId: map['staffId'] as int,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'type': type,
    'productId': productId,
    'quantity': quantity,
    'date': date.toIso8601String(),
    'staffId': staffId,
  };
}

class ChatMessage {
  final int? id;
  final int senderId;
  final int receiverId;
  final String message;
  final DateTime createdAt;
  final int isRead;

  ChatMessage({
    this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.createdAt,
    this.isRead = 0,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
    id: map['id'] as int?,
    senderId: map['senderId'] as int,
    receiverId: map['receiverId'] as int,
    message: map['message'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String),
    isRead: map['isRead'] as int? ?? 0,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'senderId': senderId,
    'receiverId': receiverId,
    'message': message,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
  };
}

class AppNotification {
  final int? id;
  final int userId;
  final String title;
  final String body;
  final String type; // order, chat, system
  final int? relatedId;
  final DateTime createdAt;
  final int isRead;

  AppNotification({
    this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.relatedId,
    required this.createdAt,
    this.isRead = 0,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) => AppNotification(
    id: map['id'] as int?,
    userId: map['userId'] as int,
    title: map['title'] as String,
    body: map['body'] as String,
    type: map['type'] as String,
    relatedId: map['relatedId'] as int?,
    createdAt: DateTime.parse(map['createdAt'] as String),
    isRead: map['isRead'] as int? ?? 0,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'userId': userId,
    'title': title,
    'body': body,
    'type': type,
    'relatedId': relatedId,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
  };
}
