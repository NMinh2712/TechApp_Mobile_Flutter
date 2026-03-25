/// Stores the analytics values rendered by the dashboard analytics screen.
class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.salesByMonth,
    required this.topProducts,
    required this.lowStockLabels,
  });

  final Map<String, double> salesByMonth;
  final Map<String, int> topProducts;
  final Map<String, int> lowStockLabels;
}
