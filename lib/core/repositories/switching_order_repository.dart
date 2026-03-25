import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/repositories/order_repository.dart';
import 'package:project_prm/core/services/connectivity_service.dart';

/// Chooses between Firebase and SQLite order repositories while keeping both stores synchronized.
class SwitchingOrderRepository implements IOrderRepository {
  SwitchingOrderRepository({
    required ConnectivityService connectivityService,
    required IOrderRepository firebaseRepository,
    required IOrderRepository sqliteRepository,
    required bool firebaseEnabled,
  }) : _connectivityService = connectivityService,
       _firebaseRepository = firebaseRepository,
       _sqliteRepository = sqliteRepository,
       _firebaseEnabled = firebaseEnabled;

  final ConnectivityService _connectivityService;
  final IOrderRepository _firebaseRepository;
  final IOrderRepository _sqliteRepository;
  final bool _firebaseEnabled;

  bool get _canUseFirebase => _firebaseEnabled && _connectivityService.isOnline;

  @override
  /// Fetches orders from Firebase when possible and refreshes the local cache for offline use.
  Future<PagedResult<OrderRecord>> getOrders(ListQuery<dynamic> query) async {
    if (_canUseFirebase) {
      try {
        final PagedResult<OrderRecord> result = await _firebaseRepository
            .getOrders(query.copyWith(page: 1, limit: 1000));
        await _sqliteRepository.replaceAll(result.items);
        return _sqliteRepository.getOrders(query);
      } catch (_) {
        return _sqliteRepository.getOrders(query);
      }
    }
    return _sqliteRepository.getOrders(query);
  }

  @override
  /// Loads a single order using the best currently available source.
  Future<OrderRecord?> getOrderById(String id) async {
    if (_canUseFirebase) {
      try {
        final OrderRecord? order = await _firebaseRepository.getOrderById(id);
        if (order != null) {
          final PagedResult<OrderRecord> cached = await _sqliteRepository
              .getOrders(const ListQuery<dynamic>(page: 1, limit: 1000));
          final List<OrderRecord> orders =
              cached.items.where((OrderRecord item) => item.id != id).toList()
                ..add(order);
          await _sqliteRepository.replaceAll(orders);
        }
        return order ?? _sqliteRepository.getOrderById(id);
      } catch (_) {
        return _sqliteRepository.getOrderById(id);
      }
    }
    return _sqliteRepository.getOrderById(id);
  }

  @override
  /// Creates an order in the preferred source and persists it locally for offline continuity.
  Future<OrderRecord> createOrder(OrderRecord order) async {
    OrderRecord saved = await _sqliteRepository.createOrder(order);
    if (_canUseFirebase) {
      try {
        saved = await _firebaseRepository.createOrder(saved);
        await _sqliteRepository.updateOrder(saved);
      } catch (_) {
        return saved;
      }
    }
    return saved;
  }

  @override
  /// Updates an order in the preferred source and refreshes the local cache.
  Future<OrderRecord> updateOrder(OrderRecord order) async {
    OrderRecord updated = await _sqliteRepository.updateOrder(order);
    if (_canUseFirebase) {
      try {
        updated = await _firebaseRepository.updateOrder(updated);
        await _sqliteRepository.updateOrder(updated);
      } catch (_) {
        return updated;
      }
    }
    return updated;
  }

  @override
  /// Deletes an order from both repositories whenever possible.
  Future<void> deleteOrder(String id) async {
    await _sqliteRepository.deleteOrder(id);
    if (_canUseFirebase) {
      try {
        await _firebaseRepository.deleteOrder(id);
      } catch (_) {
        return;
      }
    }
  }

  @override
  /// Replaces all orders in the local cache and remote source when available.
  Future<void> replaceAll(List<OrderRecord> orders) async {
    await _sqliteRepository.replaceAll(orders);
    if (_canUseFirebase) {
      await _firebaseRepository.replaceAll(orders);
    }
  }
}
