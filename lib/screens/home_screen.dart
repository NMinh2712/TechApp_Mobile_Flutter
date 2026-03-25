import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/category_screen.dart';
import 'package:project_prm/screens/dashboard_screen.dart';
import 'package:project_prm/screens/order_screen.dart';
import 'package:project_prm/screens/product_screen.dart';
import 'package:project_prm/screens/stock_movement_screen.dart';
import 'package:project_prm/screens/chat_list_screen.dart';
import 'package:project_prm/screens/notification_screen.dart';
import 'package:project_prm/screens/tag_screen.dart';
import 'package:project_prm/screens/user_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  bool _isLoading = true;
  Timer? _notificationTimer;

  List<Widget> _screenWidgets = [];
  List<BottomNavigationBarItem> _navItems = [];

  @override
  void initState() {
    super.initState();
    _loadAllData();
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

  Future<void> _loadAllData() async {
    final userProv = Provider.of<UserProvider>(context, listen: false);
    final productProv = Provider.of<ProductProvider>(context, listen: false);
    final categoryProv = Provider.of<CategoryProvider>(context, listen: false);
    final tagProv = Provider.of<TagProvider>(context, listen: false);
    final orderProv = Provider.of<OrderProvider>(context, listen: false);
    final stockProv = Provider.of<StockMovementProvider>(
      context,
      listen: false,
    );

    await userProv.load();
    await productProv.load();
    await categoryProv.load();
    await tagProv.load();
    await orderProv.load();
    await stockProv.load();

    // Load notifications for current user
    if (mounted) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.user != null) {
        final notifProv = Provider.of<NotificationProvider>(
          context,
          listen: false,
        );
        await notifProv.load(auth.user!.id!);
      }
    }

    if (mounted) {
      final role =
          Provider.of<AuthProvider>(context, listen: false).user?.role ??
          'Staff';
      final isAdmin = role.toLowerCase() == 'admin';

      if (isAdmin) {
        _screenWidgets = [
          const DashboardScreen(),
          const UserScreen(),
          const ProductScreen(),
          const CategoryScreen(),
          const TagScreen(),
          const OrderScreen(),
          const StockMovementScreen(),
          const ChatListScreen(),
        ];
        _navItems = const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Users'),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_basket),
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: 'Categories',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.label), label: 'Tags'),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.compare_arrows),
            label: 'Stock',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
        ];
      } else {
        // Staff: Dashboard, Products, Categories, Orders, Stock Movement, Chat
        _screenWidgets = [
          const DashboardScreen(),
          const ProductScreen(),
          const CategoryScreen(),
          const OrderScreen(),
          const StockMovementScreen(),
          const ChatListScreen(),
        ];
        _navItems = const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_basket),
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: 'Categories',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.compare_arrows),
            label: 'Stock',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
        ];
      }

      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final role = auth.user?.role ?? 'Staff';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.devices,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TechApp', style: TextStyle(fontSize: 18)),
                Text(
                  role,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Consumer<NotificationProvider>(
            builder: (_, notifProvider, __) {
              final unread = notifProvider.unreadCount;
              return IconButton(
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationScreen(),
                    ),
                  );
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _screenWidgets[_currentIndex],
      bottomNavigationBar: _isLoading
          ? null
          : BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() => _currentIndex = index);
              },
              items: _navItems,
            ),
    );
  }
}
