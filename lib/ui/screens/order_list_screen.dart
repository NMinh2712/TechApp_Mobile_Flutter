import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/view_models/order_view_model.dart';
import 'package:project_prm/ui/utils/formatters.dart';
import 'package:project_prm/ui/widgets/async_state_builder.dart';
import 'package:project_prm/ui/widgets/empty_state.dart';
import 'package:project_prm/ui/widgets/search_filter_bar.dart';

/// Displays the order list with status flow updates and exports.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key, required this.onOpenDetail});

  final ValueChanged<String?> onOpenDetail;

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  late final TextEditingController _searchController;

  @override
  /// Initializes the search controller and loads orders.
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderViewModel>().loadOrders();
    });
  }

  @override
  /// Releases the search controller when the screen is disposed.
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  /// Builds the order list screen.
  Widget build(BuildContext context) {
    return Consumer<OrderViewModel>(
      builder: (BuildContext context, OrderViewModel viewModel, _) {
        return AsyncStateBuilder(
          state: viewModel.state,
          errorMessage: viewModel.errorMessage,
          onRetry: viewModel.loadOrders,
          builder: (BuildContext context) {
            return ListView(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Orders',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => widget.onOpenDetail(null),
                      icon: const Icon(Icons.add),
                      label: const Text('New order'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SearchFilterBar(
                  controller: _searchController,
                  hintText: 'Search by order, user, or product id',
                  onSubmitted: viewModel.search,
                  onRefresh: () => viewModel.loadOrders(refresh: true),
                  trailing: Wrap(
                    spacing: 8,
                    children: <Widget>[
                      ...OrderStatus.values.map((OrderStatus status) {
                        return FilterChip(
                          label: Text(status.name),
                          selected: viewModel.query.orderStatus == status,
                          onSelected: (_) => viewModel.filterByStatus(
                            viewModel.query.orderStatus == status
                                ? null
                                : status,
                          ),
                        );
                      }),
                      PopupMenuButton<String>(
                        onSelected: (String value) {
                          if (value == 'csv') {
                            viewModel.exportOrdersToCsv();
                          } else {
                            viewModel.exportOrdersToJson();
                          }
                        },
                        itemBuilder: (BuildContext context) =>
                            const <PopupMenuEntry<String>>[
                              PopupMenuItem<String>(
                                value: 'json',
                                child: Text('Export JSON'),
                              ),
                              PopupMenuItem<String>(
                                value: 'csv',
                                child: Text('Export CSV'),
                              ),
                            ],
                        child: const Chip(label: Text('Export')),
                      ),
                    ],
                  ),
                ),
                if (viewModel.lastExportPath != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text('Last export: ${viewModel.lastExportPath}'),
                ],
                const SizedBox(height: 16),
                if (viewModel.orders.isEmpty)
                  const EmptyState(
                    title: 'No orders found',
                    message:
                        'Create an order or change the filters to see results.',
                  )
                else
                  ...viewModel.orders.map((order) {
                    return Card(
                      child: ListTile(
                        onTap: () => widget.onOpenDetail(order.id),
                        title: Text('Order ${order.id.substring(0, 8)}'),
                        subtitle: Text(
                          '${viewModel.getUserName(order.userId)} • ${viewModel.getProductName(order.productId)}\n${AppFormatters.dateTime(order.createdAt)}',
                        ),
                        isThreeLine: true,
                        trailing: DropdownButton<OrderStatus>(
                          value: order.status,
                          onChanged: (OrderStatus? value) {
                            if (value != null) {
                              viewModel.updateStatus(order, value);
                            }
                          },
                          items: OrderStatus.values.map((OrderStatus status) {
                            return DropdownMenuItem<OrderStatus>(
                              value: status,
                              child: Text(status.name),
                            );
                          }).toList(),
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
