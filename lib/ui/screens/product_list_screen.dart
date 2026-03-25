import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/view_models/product_view_model.dart';
import 'package:project_prm/ui/utils/formatters.dart';
import 'package:project_prm/ui/widgets/async_state_builder.dart';
import 'package:project_prm/ui/widgets/empty_state.dart';
import 'package:project_prm/ui/widgets/search_filter_bar.dart';

/// Displays the product listing with search, filters, export actions and pagination.
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key, required this.onOpenDetail});

  final ValueChanged<String?> onOpenDetail;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  late final TextEditingController _searchController;

  @override
  /// Initializes the search controller and loads the first page.
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductViewModel>().loadProducts();
    });
  }

  @override
  /// Releases the search controller when the screen is disposed.
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  /// Builds the product list screen.
  Widget build(BuildContext context) {
    return Consumer<ProductViewModel>(
      builder: (BuildContext context, ProductViewModel viewModel, _) {
        return AsyncStateBuilder(
          state: viewModel.state,
          errorMessage: viewModel.errorMessage,
          onRetry: viewModel.loadProducts,
          builder: (BuildContext context) {
            return RefreshIndicator(
              onRefresh: () => viewModel.loadProducts(refresh: true),
              child: ListView(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Products',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => widget.onOpenDetail(null),
                        icon: const Icon(Icons.add),
                        label: const Text('New product'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SearchFilterBar(
                    controller: _searchController,
                    hintText: 'Search products by name or description',
                    onSubmitted: viewModel.search,
                    onRefresh: () => viewModel.loadProducts(refresh: true),
                    trailing: Wrap(
                      spacing: 8,
                      children: <Widget>[
                        FilterChip(
                          label: const Text('Low stock only'),
                          selected: viewModel.query.onlyLowStock,
                          onSelected: viewModel.setLowStockOnly,
                        ),
                        PopupMenuButton<String>(
                          onSelected: (String value) {
                            if (value == 'csv') {
                              viewModel.exportProductsToCsv();
                            } else {
                              viewModel.exportProductsToJson();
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
                        PopupMenuButton<String>(
                          onSelected: (String value) {
                            if (value == 'csv') {
                              viewModel.importProductsFromCsv();
                            } else {
                              viewModel.importProductsFromJson();
                            }
                          },
                          itemBuilder: (BuildContext context) =>
                              const <PopupMenuEntry<String>>[
                                PopupMenuItem<String>(
                                  value: 'json',
                                  child: Text('Import JSON'),
                                ),
                                PopupMenuItem<String>(
                                  value: 'csv',
                                  child: Text('Import CSV'),
                                ),
                              ],
                          child: const Chip(label: Text('Import')),
                        ),
                      ],
                    ),
                  ),
                  if (viewModel.lastExportPath != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text('Last export: ${viewModel.lastExportPath}'),
                  ],
                  const SizedBox(height: 16),
                  if (viewModel.products.isEmpty)
                    const EmptyState(
                      title: 'No products found',
                      message:
                          'Create a product or change your filters to see results.',
                    )
                  else
                    ...viewModel.products.map((product) {
                      return Card(
                        child: ListTile(
                          onTap: () => widget.onOpenDetail(product.id),
                          leading: CircleAvatar(
                            child: Text(
                              product.name.characters.first.toUpperCase(),
                            ),
                          ),
                          title: Text(product.name),
                          subtitle: Text(
                            '${product.category.name} • ${AppFormatters.currency(product.price)}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text('${product.stock} in stock'),
                              if (product.isLowStock)
                                const Text(
                                  'Low stock',
                                  style: TextStyle(color: Colors.redAccent),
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
                            ? () =>
                                  viewModel.changePage(viewModel.query.page - 1)
                            : null,
                        child: const Text('Previous'),
                      ),
                      const SizedBox(width: 12),
                      Text('Page ${viewModel.query.page}'),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed: viewModel.hasNextPage
                            ? () =>
                                  viewModel.changePage(viewModel.query.page + 1)
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
