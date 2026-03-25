import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/paged_result.dart';

/// Defines the contract used by the UI to manage orders without depending on a data source.
abstract class IOrderRepository {
  /// Fetches a paginated list of orders using the provided filters.
  Future<PagedResult<OrderRecord>> getOrders(ListQuery<dynamic> query);

  /// Loads a single order by its identifier.
  Future<OrderRecord?> getOrderById(String id);

  /// Creates a new order record.
  Future<OrderRecord> createOrder(OrderRecord order);

  /// Updates an existing order record.
  Future<OrderRecord> updateOrder(OrderRecord order);

  /// Deletes an order by its identifier.
  Future<void> deleteOrder(String id);

  /// Replaces the local cache with the provided list of orders.
  Future<void> replaceAll(List<OrderRecord> orders);
}
