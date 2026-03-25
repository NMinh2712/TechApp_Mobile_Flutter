import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/view_models/user_view_model.dart';
import 'package:project_prm/ui/widgets/async_state_builder.dart';
import 'package:project_prm/ui/widgets/empty_state.dart';
import 'package:project_prm/ui/widgets/search_filter_bar.dart';

/// Displays the user list with filtering and navigation to detail screens.
class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key, required this.onOpenDetail});

  final ValueChanged<String?> onOpenDetail;

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  late final TextEditingController _searchController;

  @override
  /// Initializes the search controller and loads users.
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserViewModel>().loadUsers();
    });
  }

  @override
  /// Releases the search controller when the screen is disposed.
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  /// Builds the user list screen.
  Widget build(BuildContext context) {
    return Consumer<UserViewModel>(
      builder: (BuildContext context, UserViewModel viewModel, _) {
        return AsyncStateBuilder(
          state: viewModel.state,
          errorMessage: viewModel.errorMessage,
          onRetry: viewModel.loadUsers,
          builder: (BuildContext context) {
            return ListView(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Users',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => widget.onOpenDetail(null),
                      icon: const Icon(Icons.add),
                      label: const Text('New user'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SearchFilterBar(
                  controller: _searchController,
                  hintText: 'Search by name, email or phone',
                  onSubmitted: viewModel.search,
                  onRefresh: () => viewModel.loadUsers(refresh: true),
                  trailing: FilterChip(
                    label: const Text('Active users only'),
                    selected: viewModel.query.onlyActiveUsers,
                    onSelected: viewModel.setActiveUsersOnly,
                  ),
                ),
                const SizedBox(height: 16),
                if (viewModel.users.isEmpty)
                  const EmptyState(
                    title: 'No users found',
                    message:
                        'Create a user or change the filters to see results.',
                  )
                else
                  ...viewModel.users.map((user) {
                    return Card(
                      child: ListTile(
                        onTap: () => widget.onOpenDetail(user.id),
                        title: Text(user.name),
                        subtitle: Text('${user.email}\n${user.phone}'),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text('${user.orderCount} orders'),
                            Text(
                              '${user.latitude.toStringAsFixed(3)}, ${user.longitude.toStringAsFixed(3)}',
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    OutlinedButton(
                      onPressed: viewModel.query.page > 1
                          ? () => viewModel.changePage(viewModel.query.page - 1)
                          : null,
                      child: const Text('Previous'),
                    ),
                    const SizedBox(width: 12),
                    Text('Page ${viewModel.query.page}'),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: viewModel.hasNextPage
                          ? () => viewModel.changePage(viewModel.query.page + 1)
                          : null,
                      child: const Text('Next'),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
