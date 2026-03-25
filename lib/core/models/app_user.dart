import 'dart:convert';

/// Represents an end user that can place orders in the storefront.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.latitude,
    required this.longitude,
    required this.orderCount,
    required this.lastActiveAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final double latitude;
  final double longitude;
  final int orderCount;
  final DateTime lastActiveAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Creates a modified copy of the current user record.
  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    double? latitude,
    double? longitude,
    int? orderCount,
    DateTime? lastActiveAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      orderCount: orderCount ?? this.orderCount,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the user into a serializable map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'lat': latitude,
      'lon': longitude,
      'orderCount': orderCount,
      'lastActiveAt': lastActiveAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Builds a user from a serialized map.
  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      latitude: (map['lat'] as num? ?? 0).toDouble(),
      longitude: (map['lon'] as num? ?? 0).toDouble(),
      orderCount: map['orderCount'] as int? ?? 0,
      lastActiveAt:
          DateTime.tryParse(map['lastActiveAt'] as String? ?? '') ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  /// Converts the user to a JSON string.
  String toJson() => jsonEncode(toMap());

  /// Builds a user from JSON text.
  factory AppUser.fromJson(String source) {
    return AppUser.fromMap(jsonDecode(source) as Map<String, dynamic>);
  }
}
