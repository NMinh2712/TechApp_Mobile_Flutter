import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';
import 'package:project_prm/screens/order_details_screen.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  List<User> users = [];
  List<Product> products = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<UserProvider>(context, listen: false).load();
      await Provider.of<ProductProvider>(context, listen: false).load();
      await Provider.of<OrderProvider>(context, listen: false).load();
      setState(() {
        users = Provider.of<UserProvider>(
          context,
          listen: false,
        ).items.cast<User>();
        products = Provider.of<ProductProvider>(
          context,
          listen: false,
        ).items.cast<Product>();
      });
    });
  }

  Future<void> _showForm(Order? order) async {
    final _formKey = GlobalKey<FormState>();
    int userId = order?.userId ?? (users.isNotEmpty ? users.first.id! : 1);
    final statusController = TextEditingController(
      text: order?.status ?? 'Pending',
    );
    List<OrderItem> lines = [];
    int selectedProdId = products.isNotEmpty ? products.first.id! : 0;
    final qtyController = TextEditingController(text: '1');

    if (order != null) {
      lines = await Provider.of<OrderProvider>(
        context,
        listen: false,
      ).getOrderItems(order.id!);
    }

    void recalc() {}

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final totalAmount = lines.fold<double>(
              0.0,
              (sum, item) => sum + item.price * item.quantity,
            );
            final selectedProduct = products.firstWhere(
              (p) => p.id == selectedProdId,
              orElse: () => products.first,
            );
            return AlertDialog(
              title: Text(order == null ? 'Add Order' : 'Edit Order'),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<int>(
                        value: userId,
                        items: users
                            .map(
                              (u) => DropdownMenuItem(
                                value: u.id,
                                child: Text(u.name),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => userId = value ?? userId),
                        decoration: const InputDecoration(labelText: 'User'),
                      ),
                      TextFormField(
                        controller: statusController,
                        decoration: const InputDecoration(labelText: 'Status'),
                        validator: ValidationUtils.required,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: selectedProdId,
                              decoration: const InputDecoration(
                                labelText: 'Product',
                              ),
                            isExpanded: true,
                              items: products
                                  .map(
                                    (prod) => DropdownMenuItem(
                                      value: prod.id,
                                    child: Text(
                                      prod.name,
                                      overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) => setState(
                                () => selectedProdId = value ?? selectedProdId,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 90,
                            child: TextFormField(
                              controller: qtyController,
                              decoration: const InputDecoration(
                                labelText: 'Qty',
                              ),
                              keyboardType: TextInputType.number,
                              validator: ValidationUtils.nonNegativeNumber,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle),
                            onPressed: () {
                              final qty = int.tryParse(qtyController.text) ?? 1;
                              if (qty <= 0) return;
                              final item = OrderItem(
                                orderId: order?.id ?? 0,
                                productId: selectedProdId,
                                quantity: qty,
                                price: selectedProduct.price,
                              );
                              setState(() {
                                lines.add(item);
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...lines.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final line = entry.value;
                        final product = products.firstWhere(
                          (p) => p.id == line.productId,
                          orElse: () => Product(
                            id: 0,
                            name: 'Deleted',
                            price: 0,
                            categoryId: 0,
                            stock: 0,
                          ),
                        );
                        return ListTile(
                          dense: true,
                          title: Text('${product.name} x${line.quantity}'),
                          subtitle: Text(
                            'Unit: \$${line.price} | Subtotal: \$${(line.price * line.quantity).toStringAsFixed(2)}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () =>
                                setState(() => lines.removeAt(idx)),
                          ),
                        );
                      }).toList(),
                      const SizedBox(height: 8),
                      Text(
                        'Order Total: \$${totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    if (lines.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Add order items')),
                      );
                      return;
                    }
                    final orderProvider = Provider.of<OrderProvider>(
                      context,
                      listen: false,
                    );
                    final productProvider = Provider.of<ProductProvider>(
                      context,
                      listen: false,
                    );
                    final orderPayload = Order(
                      id: order?.id,
                      userId: userId,
                      total: totalAmount,
                      status: statusController.text.trim(),
                      createdAt: order?.createdAt ?? DateTime.now(),
                    );
                    if (order == null) {
                      await orderProvider.createOrder(
                        orderPayload,
                        lines,
                        productProvider,
                      );
                    } else {
                      await orderProvider.update(orderPayload);
                    }
                    Navigator.of(context).pop();
                  },
                  child: const Text('Save Order'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<OrderProvider>(context);
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Orders',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton(
                onPressed: () => _showForm(null),
                child: const Text('New Order'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: provider.items.isEmpty
                ? const Center(child: Text('No orders yet'))
                : ListView.builder(
                    itemCount: provider.items.length,
                    itemBuilder: (context, index) {
                      final ord = provider.items[index] as Order;
                      final user = users.firstWhere(
                        (u) => u.id == ord.userId,
                        orElse: () => User(
                          id: 0,
                          name: 'Unknown',
                          email: '',
                          password: '',
                          role: 'Staff',
                        ),
                      );
                      return Card(
                        child: ListTile(
                          title: Text('Order #${ord.id} • ${ord.status}'),
                          subtitle: Text(
                            'User: ${user.name} • Total: \$${ord.total.toStringAsFixed(2)} • ${DateFormat('yyyy-MM-dd').format(ord.createdAt)}',
                          ),
                          onTap: () async {
                            final items = await provider.getOrderItems(ord.id!);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrderDetailsScreen(
                                  order: ord,
                                  items: items,
                                ),
                              ),
                            );
                          },
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _showForm(ord),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  final confirmed = await showConfirmDialog(
                                    context,
                                    'Delete order',
                                    'Delete order #${ord.id}?',
                                  );
                                  if (confirmed) await provider.delete(ord.id!);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
