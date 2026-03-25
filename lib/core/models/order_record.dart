import 'dart:convert';

import 'package:project_prm/core/models/app_enums.dart';

/// Represents an order stored by the admin application.
class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.userId,
    required this.productId,
    required this.quantity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String productId;
  final int quantity;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Creates a modified copy of the current order.
  OrderRecord copyWith({
    String? id,
    String? userId,
    String? productId,
    int? quantity,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return OrderRecord(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the order into a serializable map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'productId': productId,
      'quantity': quantity,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Builds an order instance from a serialized map.
  factory OrderRecord.fromMap(Map<String, dynamic> map) {
    return OrderRecord(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      productId: map['productId'] as String? ?? '',
      quantity: map['quantity'] as int? ?? 0,
      status: OrderStatus.values.firstWhere(
        (OrderStatus value) => value.name == map['status'],
        orElse: () => OrderStatus.pending,
      ),
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  /// Converts the order to a JSON string.
  String toJson() => jsonEncode(toMap());

  /// Builds an order from JSON text.
  factory OrderRecord.fromJson(String source) {
    return OrderRecord.fromMap(jsonDecode(source) as Map<String, dynamic>);
  }
}
