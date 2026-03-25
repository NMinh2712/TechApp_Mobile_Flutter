import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/repositories/repository_helpers.dart';
import 'package:project_prm/core/services/sqlite_service.dart';

/// Stores and reads product records from SQLite for offline mode.
class SQLiteProductRepository implements IProductRepository {
  SQLiteProductRepository(this._sqliteService);

  final SQLiteService _sqliteService;
  final Uuid _uuid = const Uuid();

  @override
  /// Fetches products from SQLite and applies search, filter, sort and pagination in memory.
  Future<PagedResult<Product>> getProducts(ListQuery<dynamic> query) async {
    final Database db = await _sqliteService.database;
    final List<Map<String, Object?>> rows = await db.query('products');
    final List<Product> products = rows
        .map(_sqliteService.productFromDbMap)
        .toList();

    final Iterable<Product> filtered = products.where((Product product) {
      final String normalizedQuery = query.search.toLowerCase();
      final bool matchesSearch =
          normalizedQuery.isEmpty ||
          product.name.toLowerCase().contains(normalizedQuery) ||
          product.description.toLowerCase().contains(normalizedQuery);
      final bool matchesCategory =
          query.categoryId == null || product.category.id == query.categoryId;
      final bool matchesLowStock = !query.onlyLowStock || product.isLowStock;
      return matchesSearch && matchesCategory && matchesLowStock;
    });

    final List<Product> result = filtered.toList()
      ..sort((Product first, Product second) {
        final int multiplier = RepositoryHelpers.sortMultiplier(
          query.sortDirection,
        );
        switch (query.sortField as ProductSortField? ??
            ProductSortField.createdAt) {
          case ProductSortField.name:
            return first.name.compareTo(second.name) * multiplier;
          case ProductSortField.price:
            return first.price.compareTo(second.price) * multiplier;
          case ProductSortField.stock:
            return first.stock.compareTo(second.stock) * multiplier;
          case ProductSortField.createdAt:
            return first.createdAt.compareTo(second.createdAt) * multiplier;
        }
      });

    return RepositoryHelpers.paginate<Product>(result, query);
  }

  @override
  /// Fetches a single product by identifier from SQLite.
  Future<Product?> getProductById(String id) async {
    final Database db = await _sqliteService.database;
    final List<Map<String, Object?>> rows = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _sqliteService.productFromDbMap(rows.first);
  }

  @override
  /// Inserts a product record into SQLite.
  Future<Product> createProduct(Product product) async {
    final Database db = await _sqliteService.database;
    final DateTime now = DateTime.now();
    final Product newProduct = product.copyWith(
      id: product.id.isEmpty ? _uuid.v4() : product.id,
      createdAt: product.createdAt,
      updatedAt: now,
    );
    await db.insert(
      'products',
      _sqliteService.productToDbMap(newProduct),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return newProduct;
  }

  @override
  /// Updates a product record in SQLite.
  Future<Product> updateProduct(Product product) async {
    final Database db = await _sqliteService.database;
    final Product updated = product.copyWith(updatedAt: DateTime.now());
    await db.update(
      'products',
      _sqliteService.productToDbMap(updated),
      where: 'id = ?',
      whereArgs: <Object>[updated.id],
    );
    return updated;
  }

  @override
  /// Deletes a product record from SQLite.
  Future<void> deleteProduct(String id) async {
    final Database db = await _sqliteService.database;
    await db.delete('products', where: 'id = ?', whereArgs: <Object>[id]);
  }

  @override
  /// Replaces all SQLite product rows with a fresh synchronized copy.
  Future<void> replaceAll(List<Product> products) async {
    final Database db = await _sqliteService.database;
    await db.transaction((Transaction transaction) async {
      await transaction.delete('products');
      for (final Product product in products) {
        await transaction.insert(
          'products',
          _sqliteService.productToDbMap(product),
        );
      }
    });
  }
}
