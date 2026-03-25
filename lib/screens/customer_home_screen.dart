import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/cart_screen.dart';
import 'package:project_prm/screens/order_history_screen.dart';
import 'package:project_prm/screens/product_detail_screen.dart';
import 'package:project_prm/screens/profile_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  String categoryFilter = 'All';
  String searchText = '';
  double minPrice = 0;
  double maxPrice = 10000;
  bool inStockOnly = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<ProductProvider>(context, listen: false).load();
      await Provider.of<CategoryProvider>(context, listen: false).load();
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      if (authProvider.user != null) {
        cartProvider.currentUserId = authProvider.user!.id ?? 0;
      }
    });
  }

  List<Product> _filterProducts(
    List<Product> items,
    List<Category> categories,
  ) {
    final selectedCategory = categoryFilter != 'All'
        ? categories.firstWhere(
            (c) => c.name == categoryFilter,
            orElse: () => Category(name: 'All', description: null),
          )
        : null;
    return items.where((product) {
      if (selectedCategory != null && selectedCategory.id != null) {
        if (product.categoryId != selectedCategory.id) return false;
      }
      if (searchText.isNotEmpty &&
          !product.name.toLowerCase().contains(searchText.toLowerCase())) {
        return false;
      }
      if (product.price < minPrice || product.price > maxPrice) return false;
      if (inStockOnly && product.stock <= 0) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    final filtered = _filterProducts(
      productProvider.items.cast<Product>(),
      categoryProvider.items.cast<Category>(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tech Shop'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
            ),
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                ),
              ),
              if (cartProvider.items.isNotEmpty)
                Positioned(
                  right: 6,
                  top: 6,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: Colors.red,
                    child: Text(
                      cartProvider.items
                          .fold<int>(0, (sum, item) => sum + item.quantity)
                          .toString(),
                      style: const TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(authProvider.user?.name ?? ''),
              accountEmail: Text(authProvider.user?.email ?? ''),
              currentAccountPicture: const CircleAvatar(
                child: Icon(Icons.person),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Provider.of<AuthProvider>(context, listen: false).logout();
              },
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            height: 140,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                colors: [Color(0xFF2196F3), Color(0xFF21CBF3)],
              ),
            ),
            child: Center(
              child: Text(
                'Welcome back, ${authProvider.user?.name ?? 'Guest'}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          _buildFilters(categoryProvider),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No products found'))
                : GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 0.7,
                        ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      final lowStock = product.stock < 5;
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProductDetailScreen(product: product),
                            ),
                          );
                        },
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: product.imagePath != null
                                    ? Image.asset(
                                        product.imagePath!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Container(
                                                  color: Colors.grey[200],
                                                  child: const Icon(
                                                    Icons.broken_image,
                                                    size: 56,
                                                  ),
                                                ),
                                      )
                                    : Container(
                                        color: Colors.grey[200],
                                        child: const Icon(
                                          Icons.image,
                                          size: 56,
                                        ),
                                      ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '\$${product.price.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text('Stock: ${product.stock}'),
                                    const SizedBox(height: 6),
                                    if (lowStock)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade200,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Text(
                                          'Low Stock',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    const SizedBox(height: 8),
                                    ElevatedButton(
                                      onPressed: product.stock > 0
                                          ? () async {
                                              await cartProvider.addItem(
                                                authProvider.user!.id!,
                                                product.id!,
                                                1,
                                              );
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Added to cart',
                                                  ),
                                                ),
                                              );
                                            }
                                          : null,
                                      child: const Text('Add to cart'),
                                    ),
                                  ],
                                ),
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

  Widget _buildFilters(CategoryProvider categoryProvider) {
    final categories = categoryProvider.items
        .cast<Category>()
        .map((c) => c.name)
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() {
                      searchText = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: () {
                  _showPriceFilterDialog();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: categoryFilter == 'All',
                  onSelected: (_) => setState(() => categoryFilter = 'All'),
                ),
                const SizedBox(width: 6),
                ...categories.map((category) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: categoryFilter == category,
                      onSelected: (_) =>
                          setState(() => categoryFilter = category),
                    ),
                  );
                }).toList(),
                Switch(
                  value: inStockOnly,
                  onChanged: (value) {
                    setState(() => inStockOnly = value);
                  },
                ),
                const Text('In stock only'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPriceFilterDialog() {
    final minController = TextEditingController(text: minPrice.toString());
    final maxController = TextEditingController(text: maxPrice.toString());
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Price Range'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: minController,
                decoration: const InputDecoration(labelText: 'Min price'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: maxController,
                decoration: const InputDecoration(labelText: 'Max price'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  minPrice = double.tryParse(minController.text) ?? 0;
                  maxPrice = double.tryParse(maxController.text) ?? 10000;
                });
                Navigator.pop(context);
              },
              child: const Text('Set'),
            ),
          ],
        );
      },
    );
  }
}
