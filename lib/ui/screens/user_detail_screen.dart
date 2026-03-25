import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/view_models/user_view_model.dart';
import 'package:project_prm/ui/widgets/user_form.dart';

/// Displays the user detail and edit form.
class UserDetailScreen extends StatelessWidget {
  const UserDetailScreen({
    super.key,
    required this.userId,
    required this.onBack,
  });

  final String? userId;
  final VoidCallback onBack;

  @override
  /// Builds the user detail form for create or edit flows.
  Widget build(BuildContext context) {
    final AppUser emptyUser = AppUser(
      id: '',
      name: '',
      email: '',
      phone: '',
      latitude: 10.7769,
      longitude: 106.7009,
      orderCount: 0,
      lastActiveAt: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return Consumer<UserViewModel>(
      builder: (BuildContext context, UserViewModel viewModel, _) {
        return FutureBuilder<AppUser?>(
          future: userId == null
              ? Future<AppUser?>.value(emptyUser)
              : viewModel.getUserById(userId!),
          builder: (BuildContext context, AsyncSnapshot<AppUser?> snapshot) {
            final AppUser user = snapshot.data ?? emptyUser;
            return ListView(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      userId == null ? 'Create User' : 'Edit User',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const Spacer(),
                    if (userId != null)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await viewModel.deleteUser(user.id);
                          onBack();
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete'),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: UserForm(
                      user: user,
                      onSave: (AppUser value) async {
                        await viewModel.saveUser(value);
                        onBack();
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
