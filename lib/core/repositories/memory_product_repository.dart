import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/repositories/repository_helpers.dart';
import 'package:project_prm/core/services/in_memory_store.dart';

/// Stores product data in memory for web/testing environments where SQLite is unavailable.
class MemoryProductRepository implements IProductRepository {
  MemoryProductRepository(this._store);

  final InMemoryStore _store;
  final Uuid _uuid = const Uuid();

  @override
  Future<PagedResult<Product>> getProducts(ListQuery<dynamic> query) async {
    final Iterable<Product> filtered = _store.products.where((Product product) {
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
  Future<Product?> getProductById(String id) async {
    try {
      return _store.products.firstWhere((Product product) => product.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Product> createProduct(Product product) async {
    final Product saved = product.copyWith(
      id: product.id.isEmpty ? _uuid.v4() : product.id,
      updatedAt: DateTime.now(),
    );
    _store.products.add(saved);
    return saved;
  }

  @override
  Future<Product> updateProduct(Product product) async {
    final int index = _store.products.indexWhere(
      (Product item) => item.id == product.id,
    );
    final Product updated = product.copyWith(updatedAt: DateTime.now());
    if (index >= 0) {
      _store.products[index] = updated;
    }
    return updated;
  }

  @override
  Future<void> deleteProduct(String id) async {
    _store.products.removeWhere((Product product) => product.id == id);
  }

  @override
  Future<void> replaceAll(List<Product> products) async {
    _store.products
      ..clear()
      ..addAll(products);
  }
}
