import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/view_models/backend_validation_view_model.dart';
import 'package:project_prm/core/view_models/dashboard_view_model.dart';
import 'package:project_prm/ui/utils/formatters.dart';
import 'package:project_prm/ui/widgets/async_state_builder.dart';
import 'package:project_prm/ui/widgets/empty_state.dart';
import 'package:project_prm/ui/widgets/metric_card.dart';

/// Displays the high-level business summary for the admin dashboard.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  /// Loads dashboard metrics when the screen is first displayed.
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardViewModel>().loadSummary();
    });
  }

  @override
  /// Builds dashboard cards and support lists.
  Widget build(BuildContext context) {
    return Consumer2<DashboardViewModel, BackendValidationViewModel>(
      builder:
          (
            BuildContext context,
            DashboardViewModel viewModel,
            BackendValidationViewModel validationViewModel,
            _,
          ) {
            return AsyncStateBuilder(
              state: viewModel.state,
              errorMessage: viewModel.errorMessage,
              onRetry: viewModel.loadSummary,
              builder: (BuildContext context) {
                final summary = viewModel.summary;
                if (summary == null) {
                  return const EmptyState(
                    title: 'No dashboard data',
                    message: 'There is no summary data available yet.',
                  );
                }

                return ListView(
                  children: <Widget>[
                    Text(
                      'Overview',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: <Widget>[
                        SizedBox(
                          width: 260,
                          child: MetricCard(
                            label: 'Total Products',
                            value: '${summary.totalProducts}',
                            icon: Icons.inventory_2_outlined,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: MetricCard(
                            label: 'Total Orders',
                            value: '${summary.totalOrders}',
                            icon: Icons.receipt_long_outlined,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: MetricCard(
                            label: 'Total Users',
                            value: '${summary.totalUsers}',
                            icon: Icons.group_outlined,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: MetricCard(
                            label: 'Stock Alerts',
                            value: '${summary.lowStockProducts}',
                            icon: Icons.warning_amber_outlined,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: MetricCard(
                            label: 'Pending Orders',
                            value: '${summary.pendingOrders}',
                            icon: Icons.local_shipping_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    'Backend Validation',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: validationViewModel.isLoading
                                      ? null
                                      : () async {
                                          final ScaffoldMessengerState
                                          messenger = ScaffoldMessenger.of(
                                            context,
                                          );
                                          await validationViewModel
                                              .runValidation();
                                          if (!mounted) {
                                            return;
                                          }
                                          final bool passed =
                                              validationViewModel.lastSuccess ??
                                              false;
                                          messenger
                                            ..hideCurrentSnackBar()
                                            ..showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  passed
                                                      ? 'Backend validation passed.'
                                                      : 'Backend validation failed. Review the log output below.',
                                                ),
                                              ),
                                            );
                                        },
                                  icon: const Icon(Icons.cloud_sync_outlined),
                                  label: Text(
                                    validationViewModel.isLoading
                                        ? 'Running...'
                                        : 'Run validation',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              validationViewModel.lastRunAt == null
                                  ? 'No backend validation has been run in this app session yet.'
                                  : 'Last run: ${AppFormatters.dateTime(validationViewModel.lastRunAt!)}',
                            ),
                            const SizedBox(height: 12),
                            if (validationViewModel.logs.isEmpty)
                              const Text(
                                'This validation runs Firestore CRUD and Firebase Storage upload/delete checks using temporary smoke test records.',
                              )
                            else
                              Container(
                                constraints: const BoxConstraints(
                                  maxHeight: 220,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                                ),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: validationViewModel.logs.length,
                                  separatorBuilder:
                                      (BuildContext context, int index) =>
                                          const Divider(height: 1),
                                  itemBuilder:
                                      (BuildContext context, int index) {
                                        return Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: SelectableText(
                                            validationViewModel.logs[index],
                                          ),
                                        );
                                      },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: <Widget>[
                        SizedBox(
                          width: 520,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Recent Orders',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 12),
                                  for (final order in summary.recentOrders)
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        'Order ${order.id.substring(0, 8)}',
                                      ),
                                      subtitle: Text(
                                        AppFormatters.dateTime(order.createdAt),
                                      ),
                                      trailing: Text(order.status.name),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 520,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Low Stock Alerts',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 12),
                                  if (summary.lowStockItems.isEmpty)
                                    const Text(
                                      'All products are above the low stock threshold.',
                                    )
                                  else
                                    for (final product in summary.lowStockItems)
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(product.name),
                                        subtitle: Text(product.category.name),
                                        trailing: Text('${product.stock} left'),
                                      ),
                                ],
                              ),
                            ),
                          ),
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
