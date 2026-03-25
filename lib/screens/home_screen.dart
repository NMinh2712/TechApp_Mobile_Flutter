import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/category_screen.dart';
import 'package:project_prm/screens/dashboard_screen.dart';
import 'package:project_prm/screens/inventory_screen.dart';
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

  List<Widget> _screenWidgets = [];
  List<BottomNavigationBarItem> _navItems = [];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final userProv = Provider.of<UserProvider>(context, listen: false);
    final productProv = Provider.of<ProductProvider>(context, listen: false);
    final categoryProv = Provider.of<CategoryProvider>(context, listen: false);
    final tagProv = Provider.of<TagProvider>(context, listen: false);
    final inventoryProv = Provider.of<InventoryProvider>(
      context,
      listen: false,
    );
    final orderProv = Provider.of<OrderProvider>(context, listen: false);
    final stockProv = Provider.of<StockMovementProvider>(
      context,
      listen: false,
    );

    await userProv.load();
    await productProv.load();
    await categoryProv.load();
    await tagProv.load();
    await inventoryProv.load();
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
      final isAdmin = role == 'Admin';

      if (isAdmin) {
        _screenWidgets = [
          const DashboardScreen(),
          const UserScreen(),
          const ProductScreen(),
          const CategoryScreen(),
          const TagScreen(),
          const InventoryScreen(),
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
            icon: Icon(Icons.inventory),
            label: 'Inventory',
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
      } else {
        // Staff: Dashboard, Products (view), Inventory, Orders, Stock Movement, Chat
        _screenWidgets = [
          const DashboardScreen(),
          const ProductScreen(),
          const InventoryScreen(),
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
            icon: Icon(Icons.inventory),
            label: 'Inventory',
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
        title: Text('PRM Dashboard - $role'),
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
              selectedItemColor: Colors.blueAccent,
              unselectedItemColor: Colors.grey,
              type: BottomNavigationBarType.fixed,
              onTap: (index) {
                setState(() => _currentIndex = index);
              },
              items: _navItems,
            ),
    );
  }
}
