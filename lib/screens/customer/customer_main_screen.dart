import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/customer/customer_home_tab.dart';
import 'package:project_prm/screens/customer/customer_products_tab.dart';
import 'package:project_prm/screens/customer/customer_cart_tab.dart';
import 'package:project_prm/screens/customer/customer_chat_tab.dart';
import 'package:project_prm/screens/customer/customer_orders_tab.dart';
import 'package:project_prm/screens/customer/customer_profile_tab.dart';

class CustomerMainScreen extends StatefulWidget {
  const CustomerMainScreen({super.key});

  @override
  State<CustomerMainScreen> createState() => _CustomerMainScreenState();
}

class _CustomerMainScreenState extends State<CustomerMainScreen> {
  int _currentIndex = 0;
  final GlobalKey<CustomerProductsTabState> _productsKey = GlobalKey();
  Timer? _notificationTimer;

  void switchToProductsTab({String? category}) {
    setState(() {
      _currentIndex = 1;
    });
    if (category != null) {
      _productsKey.currentState?.setCategory(category);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final cart = Provider.of<CartProvider>(context, listen: false);
      if (auth.user != null) {
        cart.currentUserId = auth.user!.id ?? 0;
      }
      await Provider.of<ProductProvider>(context, listen: false).load();
      await Provider.of<CategoryProvider>(context, listen: false).load();
      await Provider.of<OrderProvider>(context, listen: false).load();
      if (auth.user != null) {
        await Provider.of<NotificationProvider>(
          context,
          listen: false,
        ).load(auth.user!.id!);
      }
    });
    _startNotificationPolling();
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    super.dispose();
  }

  void _startNotificationPolling() {
    _notificationTimer?.cancel();
    _notificationTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.user == null) return;
      await Provider.of<NotificationProvider>(
        context,
        listen: false,
      ).load(auth.user!.id!);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final cartCount = cartProvider.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    final tabs = [
      CustomerHomeTab(
        onCategorySelected: (cat) => switchToProductsTab(category: cat),
      ),
      CustomerProductsTab(key: _productsKey),
      const CustomerCartTab(),
      const CustomerChatTab(),
      const CustomerOrdersTab(),
      const CustomerProfileTab(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Products',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart),
            ),
            label: 'Cart',
          ),
          const NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat),
            label: 'Chat',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
