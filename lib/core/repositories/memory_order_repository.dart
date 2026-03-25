import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/repositories/order_repository.dart';
import 'package:project_prm/core/repositories/repository_helpers.dart';
import 'package:project_prm/core/services/in_memory_store.dart';

/// Stores order data in memory for web/testing environments where SQLite is unavailable.
class MemoryOrderRepository implements IOrderRepository {
  MemoryOrderRepository(this._store);

  final InMemoryStore _store;
  final Uuid _uuid = const Uuid();

  @override
  Future<PagedResult<OrderRecord>> getOrders(ListQuery<dynamic> query) async {
    final Iterable<OrderRecord> filtered = _store.orders.where((
      OrderRecord order,
    ) {
      final String normalizedQuery = query.search.toLowerCase();
      final bool matchesSearch =
          normalizedQuery.isEmpty ||
          order.id.toLowerCase().contains(normalizedQuery) ||
          order.userId.toLowerCase().contains(normalizedQuery) ||
          order.productId.toLowerCase().contains(normalizedQuery);
      final bool matchesStatus =
          query.orderStatus == null || order.status == query.orderStatus;
      final bool matchesMinDate =
          query.minDate == null || !order.createdAt.isBefore(query.minDate!);
      final bool matchesMaxDate =
          query.maxDate == null || !order.createdAt.isAfter(query.maxDate!);
      return matchesSearch && matchesStatus && matchesMinDate && matchesMaxDate;
    });

    final List<OrderRecord> result = filtered.toList()
      ..sort((OrderRecord first, OrderRecord second) {
        final int multiplier = RepositoryHelpers.sortMultiplier(
          query.sortDirection,
        );
        switch (query.sortField as OrderSortField? ??
            OrderSortField.createdAt) {
          case OrderSortField.createdAt:
            return first.createdAt.compareTo(second.createdAt) * multiplier;
          case OrderSortField.quantity:
            return first.quantity.compareTo(second.quantity) * multiplier;
          case OrderSortField.status:
            return first.status.index.compareTo(second.status.index) *
                multiplier;
        }
      });
    return RepositoryHelpers.paginate<OrderRecord>(result, query);
  }

  @override
  Future<OrderRecord?> getOrderById(String id) async {
    try {
      return _store.orders.firstWhere((OrderRecord order) => order.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<OrderRecord> createOrder(OrderRecord order) async {
    final OrderRecord saved = order.copyWith(
      id: order.id.isEmpty ? _uuid.v4() : order.id,
      updatedAt: DateTime.now(),
    );
    _store.orders.add(saved);
    return saved;
  }

  @override
  Future<OrderRecord> updateOrder(OrderRecord order) async {
    final int index = _store.orders.indexWhere(
      (OrderRecord item) => item.id == order.id,
    );
    final OrderRecord updated = order.copyWith(updatedAt: DateTime.now());
    if (index >= 0) {
      _store.orders[index] = updated;
    }
    return updated;
  }

  @override
  Future<void> deleteOrder(String id) async {
    _store.orders.removeWhere((OrderRecord order) => order.id == id);
  }

  @override
  Future<void> replaceAll(List<OrderRecord> orders) async {
    _store.orders
      ..clear()
      ..addAll(orders);
  }
}
