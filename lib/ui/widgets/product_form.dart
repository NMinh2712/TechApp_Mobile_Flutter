import 'package:flutter/material.dart';

import 'package:project_prm/core/models/category.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/ui/utils/validators.dart';
import 'package:project_prm/ui/widgets/image_picker_field.dart';

/// Captures product input used for create and edit flows.
class ProductForm extends StatefulWidget {
  const ProductForm({super.key, required this.product, required this.onSave});

  final Product product;
  final ValueChanged<Product> onSave;

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _categoryNameController;
  late final TextEditingController _categoryDescriptionController;
  late List<String> _images;

  @override
  /// Initializes field controllers from the provided product.
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product.name);
    _descriptionController = TextEditingController(
      text: widget.product.description,
    );
    _priceController = TextEditingController(
      text: widget.product.price.toString(),
    );
    _stockController = TextEditingController(
      text: widget.product.stock.toString(),
    );
    _categoryNameController = TextEditingController(
      text: widget.product.category.name,
    );
    _categoryDescriptionController = TextEditingController(
      text: widget.product.category.description ?? '',
    );
    _images = List<String>.from(widget.product.images);
  }

  @override
  /// Releases controllers when the form is disposed.
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _categoryNameController.dispose();
    _categoryDescriptionController.dispose();
    super.dispose();
  }

  @override
  /// Builds the product form inputs and submit action.
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Product name'),
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Product name'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Description'),
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Description'),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(labelText: 'Price'),
                  validator: (String? value) =>
                      Validators.positiveDouble(value, label: 'Price'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _stockController,
                  decoration: const InputDecoration(labelText: 'Stock'),
                  validator: (String? value) =>
                      Validators.nonNegativeInt(value, label: 'Stock'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _categoryNameController,
            decoration: const InputDecoration(labelText: 'Category name'),
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Category'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _categoryDescriptionController,
            decoration: const InputDecoration(
              labelText: 'Category description',
            ),
          ),
          const SizedBox(height: 16),
          Text('Images', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ImagePickerField(
            images: _images,
            onChanged: (List<String> value) => setState(() => _images = value),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              if (!_formKey.currentState!.validate()) {
                return;
              }
              widget.onSave(
                widget.product.copyWith(
                  name: _nameController.text.trim(),
                  description: _descriptionController.text.trim(),
                  price: double.parse(_priceController.text.trim()),
                  stock: int.parse(_stockController.text.trim()),
                  category: Category(
                    id: _categoryNameController.text
                        .trim()
                        .toLowerCase()
                        .replaceAll(' ', '-'),
                    name: _categoryNameController.text.trim(),
                    description:
                        _categoryDescriptionController.text.trim().isEmpty
                        ? null
                        : _categoryDescriptionController.text.trim(),
                  ),
                  images: _images,
                ),
              );
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save product'),
          ),
        ],
      ),
    );
  }
}
