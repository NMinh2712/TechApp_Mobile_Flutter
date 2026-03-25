import 'package:flutter/material.dart';
import 'package:project_prm/models/models.dart';

class OrderDetailsScreen extends StatelessWidget {
  final Order order;
  final List<OrderItem> items;

  const OrderDetailsScreen({
    super.key,
    required this.order,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${order.id} details')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status: ${order.status}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Total: \$${order.total.toStringAsFixed(2)}'),
            const SizedBox(height: 16),
            const Text(
              'Items',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => ListTile(
                title: Text('Product ID: ${item.productId}'),
                subtitle: Text(
                  'Qty: ${item.quantity} × \$${item.price.toStringAsFixed(2)}',
                ),
                trailing: Text(
                  'Subtotal: \$${(item.quantity * item.price).toStringAsFixed(2)}',
                ),
              ),
            ),
            const Divider(),
            Text(
              'Created: ${order.createdAt.toLocal().toString().split('.').first}',
            ),
          ],
        ),
      ),
    );
  }
}
