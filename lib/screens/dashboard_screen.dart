import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final inventoryProvider = Provider.of<InventoryProvider>(context);
    final orderProvider = Provider.of<OrderProvider>(context);
    final lowStockCount = productProvider.items
        .cast<Product>()
        .where((p) => p.stock <= 10)
        .toList()
        .length;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        children: [
          const Text(
            'Dashboard',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _statCard(
                'Users',
                userProvider.items.length.toString(),
                Icons.people,
              ),
              _statCard(
                'Products',
                productProvider.items.length.toString(),
                Icons.shopping_bag,
              ),
              _statCard(
                'Orders',
                orderProvider.items.length.toString(),
                Icons.receipt_long,
              ),
              _statCard('Low stock', lowStockCount.toString(), Icons.warning),
              _statCard(
                'Inventory records',
                inventoryProvider.items.length.toString(),
                Icons.inventory,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Recent Orders',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...orderProvider.items.cast<Order>().take(5).map((order) {
            return ListTile(
              title: Text('Order #${order.id}'),
              subtitle: Text(
                'Total: \$${order.total.toStringAsFixed(2)} | ${order.status}',
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Card(
      child: SizedBox(
        width: 160,
        height: 110,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Colors.blueAccent, size: 32),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }
}
