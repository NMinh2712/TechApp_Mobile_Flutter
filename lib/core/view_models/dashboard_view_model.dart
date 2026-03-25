import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/dashboard_summary.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/repositories/order_repository.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/repositories/user_repository.dart';
import 'package:project_prm/core/view_models/view_model_state.dart';

/// Aggregates dashboard summary metrics from the three main repositories.
class DashboardViewModel extends ViewModelState {
  DashboardViewModel({
    required IProductRepository productRepository,
    required IOrderRepository orderRepository,
    required IUserRepository userRepository,
  }) : _productRepository = productRepository,
       _orderRepository = orderRepository,
       _userRepository = userRepository;

  final IProductRepository _productRepository;
  final IOrderRepository _orderRepository;
  final IUserRepository _userRepository;

  DashboardSummary? _summary;
  DashboardSummary? get summary => _summary;

  /// Loads dashboard cards and supporting lists.
  Future<void> loadSummary() async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      final List<Product> products = (await _productRepository.getProducts(
        const ListQuery<dynamic>(page: 1, limit: 1000),
      )).items;
      final List<OrderRecord> orders = (await _orderRepository.getOrders(
        const ListQuery<dynamic>(page: 1, limit: 1000),
      )).items;
      final int totalUsers = (await _userRepository.getUsers(
        const ListQuery<dynamic>(page: 1, limit: 1000),
      )).total;

      _summary = DashboardSummary(
        totalProducts: products.length,
        totalOrders: orders.length,
        totalUsers: totalUsers,
        pendingOrders: orders
            .where((OrderRecord order) => order.status == OrderStatus.pending)
            .length,
        lowStockProducts: products
            .where((Product product) => product.isLowStock)
            .length,
        recentOrders:
            (orders.toList()..sort(
                  (OrderRecord a, OrderRecord b) =>
                      b.createdAt.compareTo(a.createdAt),
                ))
                .take(5)
                .toList(),
        lowStockItems: products
            .where((Product product) => product.isLowStock)
            .toList(),
      );
      setStateValue(ViewState.success);
    } catch (error) {
      setError('Unable to load dashboard summary: $error');
    }
  }
}
