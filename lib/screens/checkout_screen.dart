import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/database/database_helper.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _addressController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Initialize once to prevent keyboard flicker by rewriting controller text in build().
    final addr = Provider.of<AuthProvider>(context, listen: false).user?.address ??
        '';
    if (_addressController.text.isEmpty && addr.isNotEmpty) {
      _addressController.text = addr;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final orderProvider = Provider.of<OrderProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    final cartItems = cartProvider.items;
    final cartWithProduct = cartItems.map((item) {
      final product = productProvider.items.cast<Product>().firstWhere(
        (p) => p.id == item.productId,
        orElse: () => Product(
          id: 0,
          name: 'Unknown',
          price: 0.0,
          categoryId: 0,
          stock: 0,
        ),
      );
      return {'item': item, 'product': product};
    }).toList();
    final total = cartProvider.total(productProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cartItems.isEmpty
          ? const Center(child: Text('No items in cart'))
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SafeArea(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Order Summary',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListView.builder(
                        itemCount: cartWithProduct.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          final cartItem =
                              cartWithProduct[index]['item'] as CartItem;
                          final product =
                              cartWithProduct[index]['product'] as Product;
                          return ListTile(
                            leading: product.imagePath != null
                                ? Image.asset(
                                    product.imagePath!,
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(Icons.broken_image),
                                  )
                                : const Icon(Icons.image),
                            title: Text(product.name),
                            subtitle: Text(
                              '${cartItem.quantity} x \$${product.price.toStringAsFixed(2)} = \$${(cartItem.quantity * product.price).toStringAsFixed(2)}',
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Total: \$${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          labelText: 'Shipping Address',
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () async {
                          if (cartItems.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Cart is empty.')),
                            );
                            return;
                          }
                          if (authProvider.user == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('User not logged in.'),
                              ),
                            );
                            return;
                          }

                          setState(() => _isSubmitting = true);
                          try {
                            final user = authProvider.user!;

                            final orderId = await orderProvider.createOrder(
                              Order(
                                userId: user.id!,
                                total: total,
                                status: 'Pending',
                                createdAt: DateTime.now(),
                              ),
                              cartItems
                                  .map(
                                    (e) => OrderItem(
                                      orderId: 0,
                                      productId: e.productId,
                                      quantity: e.quantity,
                                      price: productProvider.items
                                          .cast<Product>()
                                          .firstWhere(
                                        (p) => p.id == e.productId,
                                      )
                                          .price,
                                    ),
                                  )
                                  .toList(),
                              productProvider,
                            );

                            final updatedUser = User(
                              id: user.id,
                              name: user.name,
                              email: user.email,
                              password: user.password,
                              role: user.role,
                              phone: user.phone,
                              address: _addressController.text.trim().isEmpty
                                  ? user.address
                                  : _addressController.text.trim(),
                              historyOrders: [
                                ...user.historyOrders,
                                orderId,
                              ],
                            );

                            // Keep the write operations short & atomic to reduce the chance of DB lock.
                            final db = DatabaseHelper();
                            await db.transaction((txn) async {
                              final updatedUserMap = updatedUser.toMap();
                              await txn.update(
                                'users',
                                <String, dynamic>{
                                  'history_orders':
                                      updatedUserMap['history_orders'],
                                },
                                where: 'id = ?',
                                whereArgs: [user.id],
                              );
                              await txn.delete(
                                'cart_items',
                                where: 'userId = ?',
                                whereArgs: [user.id],
                              );
                            });
                            await userProvider.load();
                            await cartProvider.load(user.id!);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Checkout thành công'),
                              ),
                            );
                            Navigator.popUntil(
                              context,
                              (route) => route.isFirst,
                            );
                          } catch (error) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Checkout failed: ${error.toString()}',
                                ),
                              ),
                            );
                          } finally {
                            if (mounted) {
                              setState(() => _isSubmitting = false);
                            }
                          }
                        },
                        child: const Text('Checkout'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
