import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';

class StockMovementScreen extends StatefulWidget {
  const StockMovementScreen({super.key});

  @override
  State<StockMovementScreen> createState() => _StockMovementScreenState();
}

class _StockMovementScreenState extends State<StockMovementScreen> {
  List<Product> products = [];
  List<User> users = [];
  String _searchQuery = '';
  String _typeFilter = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<ProductProvider>(context, listen: false).load();
      await Provider.of<UserProvider>(context, listen: false).load();
      await Provider.of<StockMovementProvider>(context, listen: false).load();
      setState(() {
        products = Provider.of<ProductProvider>(
          context,
          listen: false,
        ).items.cast<Product>();
        users = Provider.of<UserProvider>(
          context,
          listen: false,
        ).items.cast<User>();
      });
    });
  }

  Future<void> _showForm(StockMovement? move) async {
    final _formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController(
      text: move?.quantity.toString() ?? '0',
    );
    final dateController = TextEditingController(
      text: move?.date == null
          ? DateFormat('yyyy-MM-dd').format(DateTime.now())
          : DateFormat('yyyy-MM-dd').format(move!.date),
    );
    int productId =
        move?.productId ?? (products.isNotEmpty ? products.first.id! : 1);
    int staffId = move?.staffId ?? (users.isNotEmpty ? users.first.id! : 1);
    String type = move?.type ?? 'IN';

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            move == null ? 'New Stock Movement' : 'Edit Stock Movement',
          ),
          content: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  items: const [
                    DropdownMenuItem(value: 'IN', child: Text('IN')),
                    DropdownMenuItem(value: 'OUT', child: Text('OUT')),
                  ],
                  onChanged: (v) => type = v ?? type,
                  decoration: const InputDecoration(labelText: 'Type'),
                ),
                DropdownButtonFormField<int>(
                  value: productId,
                  items: products
                      .map(
                        (p) =>
                            DropdownMenuItem(value: p.id, child: Text(p.name)),
                      )
                      .toList(),
                  onChanged: (value) => productId = value ?? productId,
                  decoration: const InputDecoration(labelText: 'Product'),
                ),
                TextFormField(
                  controller: quantityController,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  keyboardType: TextInputType.number,
                  validator: ValidationUtils.nonNegativeNumber,
                ),
                TextFormField(
                  controller: dateController,
                  decoration: const InputDecoration(labelText: 'Date'),
                  readOnly: true,
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: move?.date ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (date != null) {
                      dateController.text = DateFormat(
                        'yyyy-MM-dd',
                      ).format(date);
                    }
                  },
                ),
                DropdownButtonFormField<int>(
                  value: staffId,
                  items: users
                      .map(
                        (u) =>
                            DropdownMenuItem(value: u.id, child: Text(u.name)),
                      )
                      .toList(),
                  onChanged: (value) => staffId = value ?? staffId,
                  decoration: const InputDecoration(labelText: 'Staff'),
                ),
              ],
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
                final provider = Provider.of<StockMovementProvider>(
                  context,
                  listen: false,
                );
                final productProvider = Provider.of<ProductProvider>(
                  context,
                  listen: false,
                );
                final movement = StockMovement(
                  id: move?.id,
                  type: type,
                  productId: productId,
                  quantity: int.parse(quantityController.text.trim()),
                  date: DateFormat(
                    'yyyy-MM-dd',
                  ).parse(dateController.text.trim()),
                  staffId: staffId,
                );
                if (move == null) {
                  await provider.create(movement, productProvider);
                } else {
                  await provider.update(movement);
                }
                Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<StockMovementProvider>(context);
    final allMoves = provider.items.cast<StockMovement>();
    final filtered = allMoves.where((move) {
      if (_typeFilter != 'All' && move.type != _typeFilter) return false;
      if (_searchQuery.isNotEmpty) {
        final prod = products.firstWhere(
          (p) => p.id == move.productId,
          orElse: () =>
              Product(id: 0, name: '', price: 0, categoryId: 0, stock: 0),
        );
        final q = _searchQuery.toLowerCase();
        if (!prod.name.toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Stock movements',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton(
                onPressed: () => _showForm(null),
                child: const Text('New Movement'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by product name...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['All', 'IN', 'OUT']
                  .map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(s),
                        selected: _typeFilter == s,
                        onSelected: (_) => setState(() => _typeFilter = s),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No movements found'))
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final move = filtered[index];
                      final prod = products.firstWhere(
                        (p) => p.id == move.productId,
                        orElse: () => Product(
                          id: 0,
                          name: 'Unknown',
                          price: 0,
                          categoryId: 0,
                          stock: 0,
                        ),
                      );
                      final user = users.firstWhere(
                        (u) => u.id == move.staffId,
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
                          title: Text(
                            '${move.type} • ${prod.name} • ${move.quantity}',
                          ),
                          subtitle: Text(
                            'By ${user.name} on ${DateFormat('yyyy-MM-dd').format(move.date)}',
                          ),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _showForm(move),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  final confirmed = await showConfirmDialog(
                                    context,
                                    'Delete stock movement',
                                    'Delete this movement?',
                                  );
                                  if (confirmed)
                                    await provider.delete(move.id!);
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
