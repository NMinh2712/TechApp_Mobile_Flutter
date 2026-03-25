import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/product.dart';

/// Aggregates the key metrics displayed on the dashboard screen.
class DashboardSummary {
  const DashboardSummary({
    required this.totalProducts,
    required this.totalOrders,
    required this.totalUsers,
    required this.pendingOrders,
    required this.lowStockProducts,
    required this.recentOrders,
    required this.lowStockItems,
  });

  final int totalProducts;
  final int totalOrders;
  final int totalUsers;
  final int pendingOrders;
  final int lowStockProducts;
  final List<OrderRecord> recentOrders;
  final List<Product> lowStockItems;
}
