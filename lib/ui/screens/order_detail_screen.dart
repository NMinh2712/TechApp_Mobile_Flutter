import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/view_models/order_view_model.dart';
import 'package:project_prm/ui/widgets/order_form.dart';

/// Displays the order detail and edit form.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.orderId,
    required this.onBack,
  });

  final String? orderId;
  final VoidCallback onBack;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  @override
  /// Loads lookup data for dropdown fields when the screen is displayed.
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderViewModel>().loadOrders();
    });
  }

  @override
  /// Builds the order detail form for create or edit flows.
  Widget build(BuildContext context) {
    final OrderRecord emptyOrder = OrderRecord(
      id: '',
      userId: '',
      productId: '',
      quantity: 1,
      status: OrderStatus.pending,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return Consumer<OrderViewModel>(
      builder: (BuildContext context, OrderViewModel viewModel, _) {
        return FutureBuilder<OrderRecord?>(
          future: widget.orderId == null
              ? Future<OrderRecord?>.value(emptyOrder)
              : viewModel.getOrderById(widget.orderId!),
          builder:
              (BuildContext context, AsyncSnapshot<OrderRecord?> snapshot) {
                final OrderRecord order = snapshot.data ?? emptyOrder;
                return ListView(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: widget.onBack,
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.orderId == null
                              ? 'Create Order'
                              : 'Edit Order',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Spacer(),
                        if (widget.orderId != null)
                          OutlinedButton.icon(
                            onPressed: () async {
                              await viewModel.deleteOrder(order.id);
                              widget.onBack();
                            },
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: OrderForm(
                          order: order,
                          users: viewModel.users,
                          products: viewModel.products,
                          onSave: (OrderRecord value) async {
                            await viewModel.saveOrder(value);
                            widget.onBack();
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
        );
      },
    );
  }
}
