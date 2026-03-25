import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';

class TagScreen extends StatefulWidget {
  const TagScreen({super.key});

  @override
  State<TagScreen> createState() => _TagScreenState();
}

class _TagScreenState extends State<TagScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TagProvider>(context, listen: false).load();
    });
  }

  Future<void> _showForm(Tag? tag) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: tag?.name ?? '');
    final colorController = TextEditingController(
      text: tag?.color ?? '#00aaff',
    );

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(tag == null ? 'Add Tag' : 'Edit Tag'),
          content: Form(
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
                  controller: colorController,
                  decoration: const InputDecoration(
                    labelText: 'Color hex (#xxxxxx)',
                  ),
                  validator: (value) {
                    final r = ValidationUtils.required(value);
                    if (r != null) return r;
                    if (value!.length != 7 ||
                        !RegExp(r'^#[0-9A-Fa-f]{6}\$').hasMatch(value))
                      return 'Enter valid hex color';
                    return null;
                  },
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
                final provider = Provider.of<TagProvider>(
                  context,
                  listen: false,
                );
                final newValue = Tag(
                  id: tag?.id,
                  name: nameController.text.trim(),
                  color: colorController.text.trim(),
                );
                if (tag == null) {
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
    final provider = Provider.of<TagProvider>(context);
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tags',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton(
                onPressed: () => _showForm(null),
                child: const Text('New Tag'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: provider.items.isEmpty
                ? const Center(child: Text('No tags yet'))
                : ListView.builder(
                    itemCount: provider.items.length,
                    itemBuilder: (context, index) {
                      final tag = provider.items[index] as Tag;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Color(
                              int.parse('0xff' + tag.color.substring(1)),
                            ),
                            child: const Icon(
                              Icons.bookmark,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(tag.name),
                          subtitle: Text(tag.color),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _showForm(tag),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  final confirmed = await showConfirmDialog(
                                    context,
                                    'Delete tag',
                                    'Delete ${tag.name}?',
                                  );
                                  if (confirmed) await provider.delete(tag.id!);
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
