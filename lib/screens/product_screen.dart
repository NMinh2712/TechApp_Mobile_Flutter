import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  List<Category> categories = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CategoryProvider>(context, listen: false).load().then((_) {
        setState(() {
          categories = Provider.of<CategoryProvider>(
            context,
            listen: false,
          ).items.cast<Category>();
        });
      });
      Provider.of<ProductProvider>(context, listen: false).load();
    });
  }

  Future<void> _showForm(Product? product) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: product?.name ?? '');
    final priceController = TextEditingController(
      text: product?.price.toString() ?? '',
    );
    final stockController = TextEditingController(
      text: product?.stock.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: product?.description ?? '',
    );
    int categoryId =
        product?.categoryId ??
        (categories.isNotEmpty ? categories.first.id! : 1);
    String? imagePath = product?.imagePath;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(product == null ? 'Add Product' : 'Edit Product'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: ValidationUtils.required,
                  ),
                  TextFormField(
                    controller: priceController,
                    decoration: const InputDecoration(labelText: 'Price'),
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: ValidationUtils.nonNegativeNumber,
                  ),
                  TextFormField(
                    controller: stockController,
                    decoration: const InputDecoration(labelText: 'Stock'),
                    keyboardType: TextInputType.number,
                    validator: ValidationUtils.nonNegativeNumber,
                  ),
                  DropdownButtonFormField<int>(
                    value: categoryId,
                    items: categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      categoryId = value ?? categoryId;
                    },
                    decoration: const InputDecoration(labelText: 'Category'),
                  ),
                  TextFormField(
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                          );
                          if (result != null &&
                              result.files.single.path != null) {
                            setState(
                              () => imagePath = result.files.single.path!,
                            );
                          }
                        },
                        child: const Text('Select Image'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          imagePath == null
                              ? 'No image'
                              : File(imagePath!).path.split('/').last,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
                final provider = Provider.of<ProductProvider>(
                  context,
                  listen: false,
                );
                final newValue = Product(
                  id: product?.id,
                  name: nameController.text.trim(),
                  price: double.parse(priceController.text.trim()),
                  categoryId: categoryId,
                  stock: int.parse(stockController.text.trim()),
                  description: descriptionController.text.trim(),
                  imagePath: imagePath,
                );
                if (product == null) {
                  await provider.create(newValue);
                } else {
                  await provider.update(newValue);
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
  Widget build(BuildContext context) {
    final provider = Provider.of<ProductProvider>(context);
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Products',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton(
                onPressed: () => _showForm(null),
                child: const Text('New Product'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: provider.items.isEmpty
                ? const Center(child: Text('No products yet'))
                : GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.78,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: provider.items.length,
                    itemBuilder: (context, index) {
                      final product = provider.items[index] as Product;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: product.imagePath != null
                                    ? Image.file(
                                        File(product.imagePath!),
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      )
                                    : const Icon(Icons.image, size: 60),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                product.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Price: \${product.price.toStringAsFixed(2)}',
                              ),
                              Text('Stock: ${product.stock}'),
                              const Spacer(),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    onPressed: () => _showForm(product),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete),
                                    onPressed: () async {
                                      final confirmed = await showConfirmDialog(
                                        context,
                                        'Delete product',
                                        'Delete ${product.name}?',
                                      );
                                      if (confirmed)
                                        await provider.delete(product.id!);
                                    },
                                  ),
                                ],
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
