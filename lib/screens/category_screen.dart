import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CategoryProvider>(context, listen: false).load();
    });
  }

  Future<void> _showForm(Category? category) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: category?.name ?? '');
    final descController = TextEditingController(
      text: category?.description ?? '',
    );
    String? imagePath = category?.imagePath;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(category == null ? 'Add Category' : 'Edit Category'),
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
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Description'),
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
                              () => imagePath = result.files.single.path,
                            );
                          }
                        },
                        child: const Text('Select Image'),
                      ),
                      const SizedBox(width: 14),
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
                final provider = Provider.of<CategoryProvider>(
                  context,
                  listen: false,
                );
                final newValue = Category(
                  id: category?.id,
                  name: nameController.text.trim(),
                  description: descController.text.trim(),
                  imagePath: imagePath,
                );
                if (category == null) {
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
    final provider = Provider.of<CategoryProvider>(context);
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Categories',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton(
                onPressed: () => _showForm(null),
                child: const Text('New Category'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: provider.items.isEmpty
                ? const Center(child: Text('No categories yet'))
                : ListView.builder(
                    itemCount: provider.items.length,
                    itemBuilder: (context, index) {
                      final category = provider.items[index] as Category;
                      return Card(
                        child: ListTile(
                          leading: category.imagePath != null
                              ? Image.file(
                                  File(category.imagePath!),
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                )
                              : const Icon(Icons.category),
                          title: Text(category.name),
                          subtitle: Text(category.description ?? ''),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _showForm(category),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  final confirmed = await showConfirmDialog(
                                    context,
                                    'Delete category',
                                    'Delete ${category.name}?',
                                  );
                                  if (confirmed)
                                    await provider.delete(category.id!);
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
