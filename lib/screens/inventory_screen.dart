import 'dart:async';

import 'package:flutter/material.dart';
import 'package:project_prm/database/database_helper.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'Categories'),
            ],
          ),
          const SizedBox(height: 12),
          const Expanded(
            child: TabBarView(
              children: [
                _UsersTab(),
                _CategoriesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UsersTab extends StatefulWidget {
  const _UsersTab();

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  final DatabaseHelper _db = DatabaseHelper();
  final int _limit = 50;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;

  String _search = '';
  Future<List<User>>? _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _queryUsers();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<List<User>> _queryUsers() async {
    final String pattern = '%${_search.trim()}%';
    final List<Map<String, dynamic>> rows = await _db.rawQuery(
      _search.trim().isEmpty
          ? '''
            SELECT id, name, email, password, role, phone, address, history_orders
            FROM users
            ORDER BY id DESC
            LIMIT ?
          '''
          : '''
            SELECT id, name, email, password, role, phone, address, history_orders
            FROM users
            WHERE LOWER(name) LIKE LOWER(?) OR LOWER(email) LIKE LOWER(?)
            ORDER BY id DESC
            LIMIT ?
          ''',
      _search.trim().isEmpty ? <Object?>[_limit] : <Object?>[pattern, pattern, _limit],
    );

    return rows.map((e) => User.fromMap(e)).toList();
  }

  void _refresh() {
    setState(() {
      _usersFuture = _queryUsers();
    });
  }

  Future<void> _deleteUser(User user) async {
    final confirmed = await showConfirmDialog(
      context,
      'Delete user',
      'Delete ${user.name}?',
    );
    if (!confirmed) return;
    if (user.id == null) return;

    await _db.delete('users', user.id!);
    _refresh();
  }

  Future<void> _openAdd() async {
    final didSave = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _UserAddEditPage(),
      ),
    );
    if (didSave == true) _refresh();
  }

  Future<void> _openEdit(User user) async {
    final didSave = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _UserAddEditPage(initialUser: user),
      ),
    );
    if (didSave == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocus,
                  decoration: const InputDecoration(
                    labelText: 'Search by name or email',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 350), () {
                      _search = value;
                      _refresh();
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _openAdd,
                child: const Text('Add User'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<List<User>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final users = snapshot.data ?? [];
                if (users.isEmpty) {
                  return const Center(child: Text('No users found'));
                }

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final u = users[index];
                    return Card(
                      child: ListTile(
                        title: Text(u.name),
                        subtitle: Text(u.email),
                        trailing: Wrap(
                          spacing: 8,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _openEdit(u),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteUser(u),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UserAddEditPage extends StatefulWidget {
  final User? initialUser;

  const _UserAddEditPage({this.initialUser});

  @override
  State<_UserAddEditPage> createState() => _UserAddEditPageState();
}

class _UserAddEditPageState extends State<_UserAddEditPage> {
  final DatabaseHelper _db = DatabaseHelper();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final FocusNode _nameFocus;
  late final FocusNode _emailFocus;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialUser?.name ?? '');
    _emailController =
        TextEditingController(text: widget.initialUser?.email ?? '');
    _nameFocus = FocusNode();
    _emailFocus = FocusNode();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (widget.initialUser == null) {
        // The existing schema requires password/role. We keep them local-only defaults.
        final newUser = User(
          name: _nameController.text.trim(),
          email: _emailController.text.trim().toLowerCase(),
          password: 'local123',
          role: 'customer',
          phone: null,
          address: null,
          historyOrders: const [],
        );
        await _db.insert('users', newUser.toMap());
      } else {
        final old = widget.initialUser!;
        final updatedUser = User(
          id: old.id,
          name: _nameController.text.trim(),
          email: _emailController.text.trim().toLowerCase(),
          password: old.password,
          role: old.role,
          phone: old.phone,
          address: old.address,
          historyOrders: old.historyOrders,
        );
        await _db.update('users', updatedUser.toMap(), old.id!);
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialUser == null ? 'Add User' : 'Edit User'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: ValidationUtils.required,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  focusNode: _emailFocus,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: ValidationUtils.email,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoriesTab extends StatefulWidget {
  const _CategoriesTab();

  @override
  State<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<_CategoriesTab> {
  final DatabaseHelper _db = DatabaseHelper();
  final int _limit = 50;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;

  String _search = '';
  Future<List<Category>>? _categoriesFuture;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = _queryCategories();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<List<Category>> _queryCategories() async {
    final String pattern = '%${_search.trim()}%';
    final List<Map<String, dynamic>> rows = await _db.rawQuery(
      _search.trim().isEmpty
          ? '''
            SELECT id, name, description, imagePath
            FROM categories
            ORDER BY id DESC
            LIMIT ?
          '''
          : '''
            SELECT id, name, description, imagePath
            FROM categories
            WHERE LOWER(name) LIKE LOWER(?) OR LOWER(description) LIKE LOWER(?)
            ORDER BY id DESC
            LIMIT ?
          ''',
      _search.trim().isEmpty ? <Object?>[_limit] : <Object?>[pattern, pattern, _limit],
    );

    return rows.map((e) => Category.fromMap(e)).toList();
  }

  void _refresh() {
    setState(() {
      _categoriesFuture = _queryCategories();
    });
  }

  Future<void> _deleteCategory(Category c) async {
    final confirmed = await showConfirmDialog(
      context,
      'Delete category',
      'Delete ${c.name}?',
    );
    if (!confirmed) return;
    if (c.id == null) return;

    await _db.delete('categories', c.id!);
    _refresh();
  }

  Future<void> _openAdd() async {
    final didSave = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const _CategoryAddEditPage(),
      ),
    );
    if (didSave == true) _refresh();
  }

  Future<void> _openEdit(Category c) async {
    final didSave = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _CategoryAddEditPage(initialCategory: c),
      ),
    );
    if (didSave == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocus,
                  decoration: const InputDecoration(
                    labelText: 'Search by name or description',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 350), () {
                      _search = value;
                      _refresh();
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _openAdd,
                child: const Text('Add Category'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<List<Category>>(
              future: _categoriesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final categories = snapshot.data ?? [];
                if (categories.isEmpty) {
                  return const Center(child: Text('No categories found'));
                }

                return ListView.builder(
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final c = categories[index];
                    return Card(
                      child: ListTile(
                        title: Text(c.name),
                        subtitle: Text(c.description ?? ''),
                        trailing: Wrap(
                          spacing: 8,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _openEdit(c),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                              onPressed: () => _deleteCategory(c),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryAddEditPage extends StatefulWidget {
  final Category? initialCategory;

  const _CategoryAddEditPage({this.initialCategory});

  @override
  State<_CategoryAddEditPage> createState() => _CategoryAddEditPageState();
}

class _CategoryAddEditPageState extends State<_CategoryAddEditPage> {
  final DatabaseHelper _db = DatabaseHelper();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final FocusNode _nameFocus;
  late final FocusNode _descFocus;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialCategory?.name ?? '');
    _descController = TextEditingController(
      text: widget.initialCategory?.description ?? '',
    );
    _nameFocus = FocusNode();
    _descFocus = FocusNode();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _nameFocus.dispose();
    _descFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (widget.initialCategory == null) {
        final newCategory = Category(
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          imagePath: null,
        );
        await _db.insert('categories', newCategory.toMap());
      } else {
        final old = widget.initialCategory!;
        final updated = Category(
          id: old.id,
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          imagePath: old.imagePath,
        );
        await _db.update('categories', updated.toMap(), old.id!);
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.initialCategory == null ? 'Add Category' : 'Edit Category'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: ValidationUtils.required,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descController,
                  focusNode: _descFocus,
                  decoration:
                      const InputDecoration(labelText: 'Description (optional)'),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

