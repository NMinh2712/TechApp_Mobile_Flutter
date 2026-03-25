import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    final cartItems = cartProvider.items;
    final cartWithProduct = cartItems
        .map((item) {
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
        })
        .where((element) => element['product'] != null)
        .toList();

    final total = cartProvider.total(productProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: cartWithProduct.isEmpty
          ? const Center(child: Text('Your cart is empty'))
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: cartWithProduct.length,
                    itemBuilder: (context, index) {
                      final cartItem =
                          cartWithProduct[index]['item'] as CartItem;
                      final product =
                          cartWithProduct[index]['product'] as Product;
                      return Card(
                        child: ListTile(
                          leading: product.imagePath != null
                              ? Image.asset(
                                  product.imagePath!,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.broken_image),
                                )
                              : const Icon(Icons.image),
                          title: Text(product.name),
                          subtitle: Text(
                            'Unit: \$${product.price.toStringAsFixed(2)}\nSubtotal: \$${(product.price * cartItem.quantity).toStringAsFixed(2)}',
                          ),
                          isThreeLine: true,
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle),
                                    onPressed: cartItem.quantity > 1
                                        ? () {
                                            cartProvider.updateItem(
                                              authProvider.user!.id!,
                                              product.id!,
                                              cartItem.quantity - 1,
                                            );
                                          }
                                        : null,
                                  ),
                                  Text(cartItem.quantity.toString()),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle),
                                    onPressed: cartItem.quantity < product.stock
                                        ? () {
                                            cartProvider.updateItem(
                                              authProvider.user!.id!,
                                              product.id!,
                                              cartItem.quantity + 1,
                                            );
                                          }
                                        : null,
                                  ),
                                ],
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  cartProvider.deleteItem(cartItem.id!);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Total: \$${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (cartItems.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Cart is empty')),
                            );
                            return;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CheckoutScreen(),
                            ),
                          );
                        },
                        child: const Text('Checkout'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
