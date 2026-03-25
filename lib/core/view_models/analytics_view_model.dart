import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/analytics_snapshot.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/repositories/order_repository.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/view_models/view_model_state.dart';

/// Builds the analytics dataset used by the dashboard charts and summary lists.
class AnalyticsViewModel extends ViewModelState {
  AnalyticsViewModel({
    required IOrderRepository orderRepository,
    required IProductRepository productRepository,
  }) : _orderRepository = orderRepository,
       _productRepository = productRepository;

  final IOrderRepository _orderRepository;
  final IProductRepository _productRepository;

  AnalyticsSnapshot? _snapshot;
  AnalyticsSnapshot? get snapshot => _snapshot;

  /// Loads analytics aggregates from products and orders.
  Future<void> loadAnalytics() async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      final List<OrderRecord> orders = (await _orderRepository.getOrders(
        const ListQuery<dynamic>(page: 1, limit: 1000),
      )).items;
      final List<Product> products = (await _productRepository.getProducts(
        const ListQuery<dynamic>(page: 1, limit: 1000),
      )).items;
      final Map<String, Product> productById = <String, Product>{
        for (final Product product in products) product.id: product,
      };

      final Map<String, double> salesByMonth = <String, double>{};
      final Map<String, int> topProducts = <String, int>{};
      for (final OrderRecord order in orders) {
        final Product? product = productById[order.productId];
        final String monthLabel =
            '${order.createdAt.year}-${order.createdAt.month.toString().padLeft(2, '0')}';
        final double revenue = (product?.price ?? 0) * order.quantity;
        salesByMonth.update(
          monthLabel,
          (double value) => value + revenue,
          ifAbsent: () => revenue,
        );
        topProducts.update(
          product?.name ?? 'Unknown',
          (int value) => value + order.quantity,
          ifAbsent: () => order.quantity,
        );
      }

      final Map<String, int> lowStock = <String, int>{
        for (final Product product in products.where(
          (Product product) => product.isLowStock,
        ))
          product.name: product.stock,
      };

      _snapshot = AnalyticsSnapshot(
        salesByMonth: salesByMonth,
        topProducts: Map<String, int>.fromEntries(
          topProducts.entries.toList()..sort(
            (MapEntry<String, int> a, MapEntry<String, int> b) =>
                b.value.compareTo(a.value),
          ),
        ),
        lowStockLabels: lowStock,
      );
      setStateValue(ViewState.success);
    } catch (error) {
      setError('Unable to load analytics: $error');
    }
  }
}
