import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/models/product.dart';

/// Defines the contract used by the UI to manage products without depending on a data source.
abstract class IProductRepository {
  /// Fetches a paginated list of products using the provided filters.
  Future<PagedResult<Product>> getProducts(ListQuery<dynamic> query);

  /// Loads a single product by its identifier.
  Future<Product?> getProductById(String id);

  /// Creates a new product record.
  Future<Product> createProduct(Product product);

  /// Updates an existing product record.
  Future<Product> updateProduct(Product product);

  /// Deletes a product by its identifier.
  Future<void> deleteProduct(String id);

  /// Replaces the local cache with the provided list of products.
  Future<void> replaceAll(List<Product> products);
}
