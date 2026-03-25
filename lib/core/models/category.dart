import 'dart:convert';

/// Represents a product category used to group products in the admin panel.
class Category {
  const Category({required this.id, required this.name, this.description});

  final String id;
  final String name;
  final String? description;

  /// Creates a modified copy of the current category.
  Category copyWith({String? id, String? name, String? description}) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
    );
  }

  /// Converts the category into a serializable map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
    };
  }

  /// Builds a category instance from a map payload.
  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String?,
    );
  }

  /// Converts the category into a JSON string.
  String toJson() => jsonEncode(toMap());

  /// Builds a category instance from a JSON string.
  factory Category.fromJson(String source) {
    return Category.fromMap(jsonDecode(source) as Map<String, dynamic>);
  }
}
