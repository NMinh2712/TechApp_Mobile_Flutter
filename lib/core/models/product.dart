import 'dart:convert';

import 'package:project_prm/core/models/category.dart';

/// Represents a product managed by the admin application.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.category,
    required this.images,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final int stock;
  final Category category;
  final List<String> images;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Returns whether the product is under the low stock threshold.
  bool get isLowStock => stock <= 5;

  /// Creates a modified copy of the current product.
  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    int? stock,
    Category? category,
    List<String>? images,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      category: category ?? this.category,
      images: images ?? this.images,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the product into a serializable map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'stock': stock,
      'category': category.toMap(),
      'images': images,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Builds a product instance from a serialized map.
  factory Product.fromMap(Map<String, dynamic> map) {
    final dynamic rawImages = map['images'];
    return Product(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num? ?? 0).toDouble(),
      stock: map['stock'] as int? ?? 0,
      category: Category.fromMap(
        Map<String, dynamic>.from(
          map['category'] as Map? ?? <String, dynamic>{},
        ),
      ),
      images: rawImages is List
          ? rawImages.map((dynamic item) => item.toString()).toList()
          : <String>[],
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  /// Converts the product to JSON text.
  String toJson() => jsonEncode(toMap());

  /// Builds a product from JSON text.
  factory Product.fromJson(String source) {
    return Product.fromMap(jsonDecode(source) as Map<String, dynamic>);
  }
}
