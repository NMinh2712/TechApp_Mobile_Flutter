import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/database/database_helper.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';

class CustomerCheckoutScreen extends StatefulWidget {
  const CustomerCheckoutScreen({super.key});

  @override
  State<CustomerCheckoutScreen> createState() => _CustomerCheckoutScreenState();
}

class _CustomerCheckoutScreenState extends State<CustomerCheckoutScreen> {
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isSubmitting = false;
  String _paymentMethod = 'Cash on Delivery';

  @override
  void initState() {
    super.initState();
    final addr =
        Provider.of<AuthProvider>(context, listen: false).user?.address ?? '';
    if (addr.isNotEmpty) {
      _addressController.text = addr;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _noteController.dispose();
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
      return _CheckoutItem(cartItem: item, product: product);
    }).toList();
    final subtotal = cartProvider.total(productProvider);
    final itemCount = cartItems.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF4F7FB), Color(0xFFFFFFFF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: cartItems.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primaryContainer.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.shopping_bag_outlined,
                        size: 44,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No items to checkout',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add a few products first, then come back here.',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF163B65), Color(0xFF2E7DDB)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF2E7DDB,
                            ).withValues(alpha: 0.22),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.lock_clock_outlined,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Secure checkout',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Review everything before placing your order.',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: _CheckoutStat(
                                  label: 'Items',
                                  value: '$itemCount',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _CheckoutStat(
                                  label: 'Payment',
                                  value: _paymentMethod == 'Cash on Delivery'
                                      ? 'COD'
                                      : _paymentMethod,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _CheckoutStat(
                                  label: 'Total',
                                  value: '\$${subtotal.toStringAsFixed(0)}',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Order Items Section
                    _SectionCard(
                      title: 'Order Items',
                      trailing: Text('$itemCount items'),
                      child: Column(
                        children: cartWithProduct.map((data) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    width: 50,
                                    height: 50,
                                    color: Colors.grey[100],
                                    child: data.product.imagePath != null
                                        ? Image.asset(
                                            data.product.imagePath!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(
                                                  Icons.devices,
                                                  size: 24,
                                                ),
                                          )
                                        : const Icon(Icons.devices, size: 24),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data.product.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        '${data.cartItem.quantity} x \$${data.product.price.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '\$${(data.product.price * data.cartItem.quantity).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Shipping Address
                    _SectionCard(
                      title: 'Shipping Address',
                      child: TextField(
                        controller: _addressController,
                        decoration: InputDecoration(
                          hintText: 'Enter your shipping address',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.location_on_outlined),
                        ),
                        maxLines: 2,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Method
                    _SectionCard(
                      title: 'Payment Method',
                      child: Column(
                        children: [
                          _PaymentOption(
                            icon: Icons.money,
                            title: 'Cash on Delivery',
                            selected: _paymentMethod == 'Cash on Delivery',
                            onTap: () => setState(
                              () => _paymentMethod = 'Cash on Delivery',
                            ),
                          ),
                          _PaymentOption(
                            icon: Icons.credit_card,
                            title: 'Credit Card',
                            selected: _paymentMethod == 'Credit Card',
                            onTap: () =>
                                setState(() => _paymentMethod = 'Credit Card'),
                          ),
                          _PaymentOption(
                            icon: Icons.account_balance_wallet,
                            title: 'E-Wallet',
                            selected: _paymentMethod == 'E-Wallet',
                            onTap: () =>
                                setState(() => _paymentMethod = 'E-Wallet'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Note
                    _SectionCard(
                      title: 'Order Note (Optional)',
                      child: TextField(
                        controller: _noteController,
                        decoration: InputDecoration(
                          hintText: 'Any special instructions...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        maxLines: 2,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Bill Summary
                    _SectionCard(
                      title: 'Bill Summary',
                      child: Column(
                        children: [
                          _BillRow(label: 'Subtotal', value: subtotal),
                          _BillRow(label: 'Shipping', value: 0),
                          _BillRow(label: 'Tax', value: 0),
                          const Divider(thickness: 1),
                          _BillRow(
                            label: 'Total',
                            value: subtotal,
                            isBold: true,
                            isLarge: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Place Order Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => _placeOrder(
                                context,
                                authProvider,
                                cartProvider,
                                productProvider,
                                orderProvider,
                                userProvider,
                                cartItems,
                                subtotal,
                              ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Place Order - \$${subtotal.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 16),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _placeOrder(
    BuildContext context,
    AuthProvider authProvider,
    CartProvider cartProvider,
    ProductProvider productProvider,
    OrderProvider orderProvider,
    UserProvider userProvider,
    List<CartItem> cartItems,
    double total,
  ) async {
    if (cartItems.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Cart is empty.')));
      return;
    }
    if (authProvider.user == null) return;
    if (_addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter shipping address.')),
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
        cartItems.map((e) {
          final product = productProvider.items.cast<Product>().firstWhere(
            (p) => p.id == e.productId,
            orElse: () => Product(
              id: e.productId,
              name: 'Unknown',
              price: 0,
              categoryId: 0,
              stock: 0,
            ),
          );
          return OrderItem(
            orderId: 0,
            productId: e.productId,
            quantity: e.quantity,
            price: product.price,
          );
        }).toList(),
        productProvider,
      );

      // Update user address and history, clear cart
      final updatedUser = User(
        id: user.id,
        name: user.name,
        email: user.email,
        password: user.password,
        role: user.role,
        phone: user.phone,
        address: _addressController.text.trim(),
        historyOrders: [...user.historyOrders, orderId],
      );

      final db = DatabaseHelper();
      await db.transaction((txn) async {
        final updatedUserMap = updatedUser.toMap();
        await txn.update(
          'users',
          <String, dynamic>{
            'history_orders': updatedUserMap['history_orders'],
            'address': updatedUserMap['address'],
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
      await productProvider.load();

      if (!context.mounted) return;

      // Show success dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const Icon(Icons.check_circle, color: Colors.green, size: 72),
              const SizedBox(height: 16),
              const Text(
                'Order Placed!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Order #$orderId has been placed successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 4),
              Text(
                'Total: \$${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Back to main screen
                },
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      );
    } catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Checkout failed: $error')));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}

class _CheckoutItem {
  final CartItem cartItem;
  final Product product;

  _CheckoutItem({required this.cartItem, required this.product});
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({required this.title, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Colors.grey[300]!,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
              : null,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey[600],
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const Spacer(),
            if (selected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _CheckoutStat extends StatelessWidget {
  final String label;
  final String value;

  const _CheckoutStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isBold;
  final bool isLarge;

  const _BillRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isLarge ? 18 : 14,
            ),
          ),
          Text(
            value == 0 && !isBold ? 'Free' : '\$${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isLarge ? 18 : 14,
              color: isLarge ? Theme.of(context).colorScheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}
