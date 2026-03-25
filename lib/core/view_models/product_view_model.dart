import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/category.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/services/export_service.dart';
import 'package:project_prm/core/services/import_service.dart';
import 'package:project_prm/core/services/notification_service.dart';
import 'package:project_prm/core/services/storage_service.dart';
import 'package:project_prm/core/view_models/view_model_state.dart';

/// Coordinates product CRUD, filtering, import/export and low stock notifications.
class ProductViewModel extends ViewModelState {
  ProductViewModel({
    required IProductRepository repository,
    required StorageService storageService,
    required ExportService exportService,
    required ImportService importService,
    required NotificationService notificationService,
  }) : _repository = repository,
       _storageService = storageService,
       _exportService = exportService,
       _importService = importService,
       _notificationService = notificationService;

  final IProductRepository _repository;
  final StorageService _storageService;
  final ExportService _exportService;
  final ImportService _importService;
  final NotificationService _notificationService;

  ListQuery<dynamic> _query = const ListQuery<dynamic>(
    sortField: ProductSortField.createdAt,
    limit: 8,
  );
  PagedResult<Product> _result = const PagedResult<Product>(
    items: <Product>[],
    page: 1,
    limit: 8,
    total: 0,
  );
  String? _lastExportPath;

  List<Product> get products => _result.items;
  ListQuery<dynamic> get query => _query;
  int get totalProducts => _result.total;
  bool get hasNextPage => _result.hasNextPage;
  String? get lastExportPath => _lastExportPath;

  /// Loads a single product by identifier for the detail screen.
  Future<Product?> getProductById(String id) {
    return _repository.getProductById(id);
  }

  /// Returns category options derived from currently loaded products.
  List<Category> get categories {
    final Map<String, Category> categories = <String, Category>{
      for (final Product product in _result.items)
        product.category.id: product.category,
    };
    return categories.values.toList()
      ..sort((Category a, Category b) => a.name.compareTo(b.name));
  }

  /// Loads a page of products using the current filters.
  Future<void> loadProducts({bool refresh = false}) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      if (refresh) {
        _query = _query.copyWith(page: 1);
      }
      _result = await _repository.getProducts(_query);
      for (final Product product in _result.items.where(
        (Product product) => product.isLowStock,
      )) {
        await _notificationService.showLowStockNotification(
          productName: product.name,
          stock: product.stock,
        );
      }
      setStateValue(ViewState.success);
    } catch (error) {
      setError('Unable to load products: $error');
    }
  }

  /// Updates the active search term and reloads the first page.
  Future<void> search(String value) async {
    _query = _query.copyWith(search: value, page: 1);
    await loadProducts();
  }

  /// Updates the active category filter and reloads the first page.
  Future<void> filterByCategory(String? categoryId) async {
    _query = categoryId == null || categoryId.isEmpty
        ? _query.copyWith(page: 1, clearCategoryId: true)
        : _query.copyWith(page: 1, categoryId: categoryId);
    await loadProducts();
  }

  /// Enables or disables the low stock filter and reloads the list.
  Future<void> setLowStockOnly(bool value) async {
    _query = _query.copyWith(page: 1, onlyLowStock: value);
    await loadProducts();
  }

  /// Navigates to a specific page in the paginated list.
  Future<void> changePage(int page) async {
    _query = _query.copyWith(page: page);
    await loadProducts();
  }

  /// Creates or updates a product after uploading any local image paths.
  Future<void> saveProduct(Product product) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      final List<String> uploadedImages = await Future.wait(
        product.images.map((String imagePath) async {
          if (imagePath.startsWith('http')) {
            return imagePath;
          }
          return _storageService.uploadProductImage(imagePath);
        }),
      );

      final Product prepared = product.copyWith(
        images: uploadedImages,
        updatedAt: DateTime.now(),
      );

      if (prepared.id.isEmpty) {
        await _repository.createProduct(prepared);
      } else {
        await _repository.updateProduct(prepared);
      }
      await loadProducts(refresh: true);
    } catch (error) {
      setError('Unable to save product: $error');
    }
  }

  /// Deletes a product and refreshes the current product list.
  Future<void> deleteProduct(String id) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      await _repository.deleteProduct(id);
      await loadProducts(refresh: true);
    } catch (error) {
      setError('Unable to delete product: $error');
    }
  }

  /// Exports the currently visible product list to JSON.
  Future<void> exportProductsToJson() async {
    final String path = await _exportService.exportJson(
      fileName: 'products_export',
      rows: _result.items.map((Product product) => product.toMap()).toList(),
    );
    _lastExportPath = path;
    notifyListeners();
  }

  /// Exports the currently visible product list to CSV.
  Future<void> exportProductsToCsv() async {
    final String path = await _exportService.exportCsv(
      fileName: 'products_export',
      headers: <String>[
        'id',
        'name',
        'description',
        'price',
        'stock',
        'category',
      ],
      rows: _result.items.map((Product product) {
        return <dynamic>[
          product.id,
          product.name,
          product.description,
          product.price,
          product.stock,
          product.category.name,
        ];
      }).toList(),
    );
    _lastExportPath = path;
    notifyListeners();
  }

  /// Imports products from JSON and replaces the current repository contents.
  Future<void> importProductsFromJson() async {
    final List<Map<String, dynamic>> rows = await _importService.importJson();
    await _replaceProductsFromRows(rows);
  }

  /// Imports products from CSV and replaces the current repository contents.
  Future<void> importProductsFromCsv() async {
    final List<Map<String, dynamic>> rows = await _importService.importCsv();
    await _replaceProductsFromRows(rows);
  }

  /// Converts imported rows into products and replaces the current repository contents.
  Future<void> _replaceProductsFromRows(List<Map<String, dynamic>> rows) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      final List<Product> imported = rows.map((Map<String, dynamic> row) {
        final String categoryName =
            row['category']?.toString() ??
            row['categoryName']?.toString() ??
            'General';
        return Product(
          id: row['id']?.toString() ?? '',
          name: row['name']?.toString() ?? '',
          description: row['description']?.toString() ?? '',
          price: double.tryParse(row['price']?.toString() ?? '0') ?? 0,
          stock: int.tryParse(row['stock']?.toString() ?? '0') ?? 0,
          category: Category(
            id: categoryName.toLowerCase().replaceAll(' ', '-'),
            name: categoryName,
            description: row['categoryDescription']?.toString(),
          ),
          images: (row['images']?.toString() ?? '')
              .split('|')
              .where((String value) => value.trim().isNotEmpty)
              .toList(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }).toList();

      await _repository.replaceAll(imported);
      await loadProducts(refresh: true);
    } catch (error) {
      setError('Unable to import products: $error');
    }
  }
}
