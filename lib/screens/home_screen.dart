import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/category_screen.dart';
import 'package:project_prm/screens/dashboard_screen.dart';
import 'package:project_prm/screens/inventory_screen.dart';
import 'package:project_prm/screens/order_screen.dart';
import 'package:project_prm/screens/product_screen.dart';
import 'package:project_prm/screens/stock_movement_screen.dart';
import 'package:project_prm/screens/tag_screen.dart';
import 'package:project_prm/screens/user_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screenWidgets;

  @override
  void initState() {
    super.initState();
    _screenWidgets = [
      const DashboardScreen(),
      const UserScreen(),
      const ProductScreen(),
      const CategoryScreen(),
      const TagScreen(),
      const InventoryScreen(),
      const OrderScreen(),
      const StockMovementScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final role = auth.user?.role ?? 'Staff';

    final items = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.dashboard),
        label: 'Dashboard',
      ),
      const BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Users'),
      const BottomNavigationBarItem(
        icon: Icon(Icons.shopping_basket),
        label: 'Products',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.category),
        label: 'Categories',
      ),
      const BottomNavigationBarItem(icon: Icon(Icons.label), label: 'Tags'),
      const BottomNavigationBarItem(
        icon: Icon(Icons.inventory),
        label: 'Inventory',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.receipt_long),
        label: 'Orders',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.compare_arrows),
        label: 'Stock',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('PRM Dashboard - $role'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
          ),
        ],
      ),
      body: _screenWidgets[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.blueAccent,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (role == 'Staff' && (index == 1 || index == 3 || index == 4)) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Staff cannot access this module')),
            );
            return;
          }
          setState(() => _currentIndex = index);
        },
        items: items,
      ),
    );
  }
}
