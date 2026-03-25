import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/order_details_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final orderProvider = Provider.of<OrderProvider>(context);

    if (authProvider.user == null) {
      return const Scaffold(body: Center(child: Text('Please login first')));
    }

    return FutureBuilder<List<Order>>(
      future: orderProvider.getOrdersByUser(authProvider.user!.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final orders = snapshot.data ?? [];

        return Scaffold(
          appBar: AppBar(title: const Text('My Orders')),
          body: orders.isEmpty
              ? const Center(child: Text('No orders yet'))
              : ListView.builder(
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return Card(
                      child: ListTile(
                        title: Text('Order #${order.id}'),
                        subtitle: Text(
                          '${DateFormat('yyyy-MM-dd HH:mm').format(order.createdAt)} • Status: ${order.status}',
                        ),
                        trailing: Text('\$${order.total.toStringAsFixed(2)}'),
                        onTap: () async {
                          final items = await orderProvider.getOrderItems(
                            order.id!,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderDetailsScreen(
                                order: order,
                                items: items,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
