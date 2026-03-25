import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/services/connectivity_service.dart';

/// Chooses between Firebase and SQLite product repositories while keeping both stores synchronized.
class SwitchingProductRepository implements IProductRepository {
  SwitchingProductRepository({
    required ConnectivityService connectivityService,
    required IProductRepository firebaseRepository,
    required IProductRepository sqliteRepository,
    required bool firebaseEnabled,
  }) : _connectivityService = connectivityService,
       _firebaseRepository = firebaseRepository,
       _sqliteRepository = sqliteRepository,
       _firebaseEnabled = firebaseEnabled;

  final ConnectivityService _connectivityService;
  final IProductRepository _firebaseRepository;
  final IProductRepository _sqliteRepository;
  final bool _firebaseEnabled;

  bool get _canUseFirebase => _firebaseEnabled && _connectivityService.isOnline;

  @override
  /// Fetches products from Firebase when possible and refreshes the local cache as a fallback source.
  Future<PagedResult<Product>> getProducts(ListQuery<dynamic> query) async {
    if (_canUseFirebase) {
      try {
        final PagedResult<Product> result = await _firebaseRepository
            .getProducts(query.copyWith(page: 1, limit: 1000));
        await _sqliteRepository.replaceAll(result.items);
        return _sqliteRepository.getProducts(query);
      } catch (_) {
        return _sqliteRepository.getProducts(query);
      }
    }
    return _sqliteRepository.getProducts(query);
  }

  @override
  /// Loads a single product using the best currently available source.
  Future<Product?> getProductById(String id) async {
    if (_canUseFirebase) {
      try {
        final Product? product = await _firebaseRepository.getProductById(id);
        if (product != null) {
          final PagedResult<Product> cached = await _sqliteRepository
              .getProducts(const ListQuery<dynamic>(page: 1, limit: 1000));
          final List<Product> products =
              cached.items.where((Product item) => item.id != id).toList()
                ..add(product);
          await _sqliteRepository.replaceAll(products);
        }
        return product ?? _sqliteRepository.getProductById(id);
      } catch (_) {
        return _sqliteRepository.getProductById(id);
      }
    }
    return _sqliteRepository.getProductById(id);
  }

  @override
  /// Creates a product in the preferred source and persists it locally for offline continuity.
  Future<Product> createProduct(Product product) async {
    Product saved = await _sqliteRepository.createProduct(product);
    if (_canUseFirebase) {
      try {
        saved = await _firebaseRepository.createProduct(saved);
        await _sqliteRepository.updateProduct(saved);
      } catch (_) {
        return saved;
      }
    }
    return saved;
  }

  @override
  /// Updates a product in the preferred source and refreshes the local cache.
  Future<Product> updateProduct(Product product) async {
    Product updated = await _sqliteRepository.updateProduct(product);
    if (_canUseFirebase) {
      try {
        updated = await _firebaseRepository.updateProduct(updated);
        await _sqliteRepository.updateProduct(updated);
      } catch (_) {
        return updated;
      }
    }
    return updated;
  }

  @override
  /// Deletes a product from both repositories whenever possible.
  Future<void> deleteProduct(String id) async {
    await _sqliteRepository.deleteProduct(id);
    if (_canUseFirebase) {
      try {
        await _firebaseRepository.deleteProduct(id);
      } catch (_) {
        return;
      }
    }
  }

  @override
  /// Replaces all products in the local cache and remote source when available.
  Future<void> replaceAll(List<Product> products) async {
    await _sqliteRepository.replaceAll(products);
    if (_canUseFirebase) {
      await _firebaseRepository.replaceAll(products);
    }
  }
}
