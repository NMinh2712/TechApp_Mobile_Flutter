import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/models/category.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/view_models/product_view_model.dart';
import 'package:project_prm/ui/widgets/image_carousel.dart';
import 'package:project_prm/ui/widgets/product_form.dart';

/// Displays the product detail and edit form.
class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
    required this.onBack,
  });

  final String? productId;
  final VoidCallback onBack;

  @override
  /// Builds the product detail form for create or edit flows.
  Widget build(BuildContext context) {
    final Product emptyProduct = Product(
      id: '',
      name: '',
      description: '',
      price: 0,
      stock: 0,
      category: const Category(id: 'general', name: 'General'),
      images: const <String>[],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return Consumer<ProductViewModel>(
      builder: (BuildContext context, ProductViewModel viewModel, _) {
        return FutureBuilder<Product?>(
          future: productId == null
              ? Future<Product?>.value(emptyProduct)
              : viewModel.getProductById(productId!),
          builder: (BuildContext context, AsyncSnapshot<Product?> snapshot) {
            final Product product = snapshot.data ?? emptyProduct;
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
                      productId == null ? 'Create Product' : 'Edit Product',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const Spacer(),
                    if (productId != null)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await viewModel.deleteProduct(product.id);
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ImageCarousel(images: product.images),
                        const SizedBox(height: 20),
                        ProductForm(
                          product: product,
                          onSave: (Product value) async {
                            await viewModel.saveProduct(value);
                            onBack();
                          },
                        ),
                      ],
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
