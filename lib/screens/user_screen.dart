import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/utils/validation_utils.dart';
import 'package:project_prm/widgets/confirm_dialog.dart';

class UserScreen extends StatefulWidget {
  const UserScreen({super.key});

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<UserProvider>(context, listen: false).load();
    });
  }

  Future<void> _showForm(User? user) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: user?.name ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final passwordController = TextEditingController(
      text: user?.password ?? '',
    );
    final roleController = TextEditingController(
      text: (user?.role.toLowerCase() == 'staff') ? 'staff' : 'customer',
    );
    final isAdminUser = user?.role.toLowerCase() == 'admin';

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(user == null ? 'Add User' : 'Edit User'),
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
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: ValidationUtils.email,
                  ),
                  TextFormField(
                    controller: passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    validator: (value) {
                      final r = ValidationUtils.minLength(value, 6);
                      if (r != null) return r;
                      return null;
                    },
                  ),
                  if (isAdminUser)
                    TextFormField(
                      initialValue: 'Admin',
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Role',
                        helperText: 'Admin role is protected',
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      value: ['staff', 'customer'].contains(roleController.text)
                          ? roleController.text
                          : 'customer',
                      items: const [
                        DropdownMenuItem(
                          value: 'customer',
                          child: Text('User'),
                        ),
                        DropdownMenuItem(value: 'staff', child: Text('Staff')),
                      ],
                      onChanged: (v) => roleController.text = v ?? 'customer',
                      decoration: const InputDecoration(labelText: 'Role'),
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
                final provider = Provider.of<UserProvider>(
                  context,
                  listen: false,
                );
                final newUser = User(
                  id: user?.id,
                  name: nameController.text.trim(),
                  email: emailController.text.trim(),
                  password: passwordController.text.trim(),
                  role: isAdminUser ? user!.role : roleController.text.trim(),
                  isBanned: user?.isBanned ?? false,
                  phone: user?.phone,
                  address: user?.address,
                  historyOrders: user?.historyOrders ?? const [],
                );
                if (user == null) {
                  await provider.create(newUser);
                } else {
                  await provider.update(newUser);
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
    final provider = Provider.of<UserProvider>(context);
    final authUser = Provider.of<AuthProvider>(context, listen: false).user;
    final allUsers = provider.items.cast<User>();
    final filtered = _searchQuery.isEmpty
        ? allUsers
        : allUsers
              .where(
                (u) =>
                    u.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    u.email.toLowerCase().contains(_searchQuery.toLowerCase()),
              )
              .toList();

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Users',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton(
                onPressed: () => _showForm(null),
                child: const Text('New User'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name or email...',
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
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No users found'))
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final user = filtered[index];
                      final isAdminUser = user.role.toLowerCase() == 'admin';
                      final canBan = !isAdminUser;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: user.isBanned
                                ? Colors.red.shade100
                                : Colors.blue.shade100,
                            child: Icon(
                              user.isBanned ? Icons.block : Icons.person,
                              color: user.isBanned ? Colors.red : Colors.blue,
                            ),
                          ),
                          title: Text(user.name),
                          subtitle: Text(
                            '${user.email} • ${isAdminUser
                                ? 'Admin'
                                : user.role.toLowerCase() == 'staff'
                                ? 'Staff'
                                : 'User'} • ${user.isBanned ? 'Banned' : 'Active'}',
                          ),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _showForm(user),
                              ),
                              IconButton(
                                icon: Icon(
                                  user.isBanned
                                      ? Icons.lock_open_rounded
                                      : Icons.block_rounded,
                                  color: canBan
                                      ? (user.isBanned
                                            ? Colors.green
                                            : Colors.red)
                                      : Colors.grey,
                                ),
                                tooltip: user.isBanned
                                    ? 'Unban account'
                                    : 'Ban account',
                                onPressed: !canBan
                                    ? null
                                    : () async {
                                        final confirmed = await showConfirmDialog(
                                          context,
                                          user.isBanned
                                              ? 'Unban account'
                                              : 'Ban account',
                                          user.isBanned
                                              ? 'Allow ${user.name} to login again?'
                                              : 'Ban ${user.name}? This account will not be able to login.',
                                        );
                                        if (!confirmed) return;
                                        await provider.setBanned(
                                          user,
                                          !user.isBanned,
                                        );
                                        if (authUser?.id == user.id &&
                                            !user.isBanned) {
                                          Provider.of<AuthProvider>(
                                            context,
                                            listen: false,
                                          ).logout();
                                        }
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
