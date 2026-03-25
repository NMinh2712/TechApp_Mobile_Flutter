import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Product> products = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<ProductProvider>(context, listen: false).load();
      await Provider.of<InventoryProvider>(context, listen: false).load();
      setState(() {
        products = Provider.of<ProductProvider>(
          context,
          listen: false,
        ).items.cast<Product>();
      });
    });
  }

  Future<void> _showForm(Inventory? inventory) async {
    final _formKey = GlobalKey<FormState>();
    final warehouseController = TextEditingController(
      text: inventory?.warehouseId ?? 'WH-1',
    );
    final quantityController = TextEditingController(
      text: inventory?.quantity.toString() ?? '0',
    );
    int productId =
        inventory?.productId ?? (products.isNotEmpty ? products.first.id! : 1);

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(inventory == null ? 'Add Inventory' : 'Edit Inventory'),
          content: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                  controller: warehouseController,
                  decoration: const InputDecoration(labelText: 'Warehouse ID'),
                  validator: ValidationUtils.required,
                ),
                TextFormField(
                  controller: quantityController,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  keyboardType: TextInputType.number,
                  validator: ValidationUtils.nonNegativeNumber,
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
                final provider = Provider.of<InventoryProvider>(
                  context,
                  listen: false,
                );
                final newValue = Inventory(
                  id: inventory?.id,
                  productId: productId,
                  warehouseId: warehouseController.text.trim(),
                  quantity: int.parse(quantityController.text.trim()),
                );
                if (inventory == null) {
                  await provider.create(newValue);
                } else {
                  await provider.update(newValue);
                }
                await Provider.of<ProductProvider>(
                  context,
                  listen: false,
                ).load();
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
  Widget build(BuildContext context) {
    final invProvider = Provider.of<InventoryProvider>(context);
    final prodProvider = Provider.of<ProductProvider>(context);

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Inventory',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton(
                onPressed: () => _showForm(null),
                child: const Text('New Inventory'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: invProvider.items.isEmpty
                ? const Center(child: Text('No inventory entries yet'))
                : ListView.builder(
                    itemCount: invProvider.items.length,
                    itemBuilder: (context, index) {
                      final inv = invProvider.items[index] as Inventory;
                      final product = prodProvider.items
                          .cast<Product>()
                          .firstWhere(
                            (p) => p.id == inv.productId,
                            orElse: () => Product(
                              id: 0,
                              name: 'Unknown',
                              price: 0,
                              categoryId: 0,
                              stock: 0,
                            ),
                          );
                      return Card(
                        child: ListTile(
                          title: Text('${product.name} | ${inv.warehouseId}'),
                          subtitle: Text('Quantity: ${inv.quantity}'),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _showForm(inv),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  final confirmed = await showConfirmDialog(
                                    context,
                                    'Delete inventory',
                                    'Delete inventory for ${product.name}?',
                                  );
                                  if (confirmed)
                                    await invProvider.delete(inv.id!);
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
