import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/category.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/core/repositories/order_repository.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/repositories/user_repository.dart';
import 'package:project_prm/core/services/export_service.dart';
import 'package:project_prm/core/view_models/view_model_state.dart';

/// Coordinates order CRUD, status updates, filtering and exports.
class OrderViewModel extends ViewModelState {
  OrderViewModel({
    required IOrderRepository repository,
    required IUserRepository userRepository,
    required IProductRepository productRepository,
    required ExportService exportService,
  }) : _repository = repository,
       _userRepository = userRepository,
       _productRepository = productRepository,
       _exportService = exportService;

  final IOrderRepository _repository;
  final IUserRepository _userRepository;
  final IProductRepository _productRepository;
  final ExportService _exportService;

  ListQuery<dynamic> _query = const ListQuery<dynamic>(
    sortField: OrderSortField.createdAt,
    limit: 8,
  );
  PagedResult<OrderRecord> _result = const PagedResult<OrderRecord>(
    items: <OrderRecord>[],
    page: 1,
    limit: 8,
    total: 0,
  );
  List<AppUser> _users = <AppUser>[];
  List<Product> _products = <Product>[];
  String? _lastExportPath;

  List<OrderRecord> get orders => _result.items;
  List<AppUser> get users => _users;
  List<Product> get products => _products;
  ListQuery<dynamic> get query => _query;
  bool get hasNextPage => _result.hasNextPage;
  String? get lastExportPath => _lastExportPath;

  /// Loads a single order by identifier for the detail screen.
  Future<OrderRecord?> getOrderById(String id) {
    return _repository.getOrderById(id);
  }

  /// Loads orders together with user and product lookup data.
  Future<void> loadOrders({bool refresh = false}) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      if (refresh) {
        _query = _query.copyWith(page: 1);
      }
      _result = await _repository.getOrders(_query);
      _users = (await _userRepository.getUsers(
        const ListQuery<dynamic>(page: 1, limit: 1000),
      )).items;
      _products = (await _productRepository.getProducts(
        const ListQuery<dynamic>(page: 1, limit: 1000),
      )).items;
      setStateValue(ViewState.success);
    } catch (error) {
      setError('Unable to load orders: $error');
    }
  }

  /// Updates the current order search term and reloads the list.
  Future<void> search(String value) async {
    _query = _query.copyWith(search: value, page: 1);
    await loadOrders();
  }

  /// Filters the order list by status and reloads the first page.
  Future<void> filterByStatus(OrderStatus? status) async {
    _query = status == null
        ? _query.copyWith(page: 1, clearOrderStatus: true)
        : _query.copyWith(page: 1, orderStatus: status);
    await loadOrders();
  }

  /// Filters the order list by a created-at date range.
  Future<void> filterByDateRange(DateTime? start, DateTime? end) async {
    _query = _query.copyWith(
      page: 1,
      minDate: start,
      maxDate: end,
      clearMinDate: start == null,
      clearMaxDate: end == null,
    );
    await loadOrders();
  }

  /// Changes the current list page.
  Future<void> changePage(int page) async {
    _query = _query.copyWith(page: page);
    await loadOrders();
  }

  /// Creates or updates an order record.
  Future<void> saveOrder(OrderRecord order) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      if (order.id.isEmpty) {
        await _repository.createOrder(order);
      } else {
        await _repository.updateOrder(order);
      }
      await loadOrders(refresh: true);
    } catch (error) {
      setError('Unable to save order: $error');
    }
  }

  /// Updates the order status without changing other order fields.
  Future<void> updateStatus(OrderRecord order, OrderStatus status) async {
    await saveOrder(order.copyWith(status: status, updatedAt: DateTime.now()));
  }

  /// Deletes an order and refreshes the list.
  Future<void> deleteOrder(String id) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      await _repository.deleteOrder(id);
      await loadOrders(refresh: true);
    } catch (error) {
      setError('Unable to delete order: $error');
    }
  }

  /// Exports the current order list to JSON.
  Future<void> exportOrdersToJson() async {
    final String path = await _exportService.exportJson(
      fileName: 'orders_export',
      rows: _result.items.map((OrderRecord order) => order.toMap()).toList(),
    );
    _lastExportPath = path;
    notifyListeners();
  }

  /// Exports the current order list to CSV.
  Future<void> exportOrdersToCsv() async {
    final String path = await _exportService.exportCsv(
      fileName: 'orders_export',
      headers: <String>[
        'id',
        'userId',
        'productId',
        'quantity',
        'status',
        'createdAt',
      ],
      rows: _result.items.map((OrderRecord order) {
        return <dynamic>[
          order.id,
          order.userId,
          order.productId,
          order.quantity,
          order.status.name,
          order.createdAt.toIso8601String(),
        ];
      }).toList(),
    );
    _lastExportPath = path;
    notifyListeners();
  }

  /// Resolves a user name for a given order.
  String getUserName(String userId) {
    return _users
        .firstWhere(
          (AppUser user) => user.id == userId,
          orElse: () => AppUser(
            id: '',
            name: 'Unknown user',
            email: '',
            phone: '',
            latitude: 0,
            longitude: 0,
            orderCount: 0,
            lastActiveAt: DateTime.now(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        )
        .name;
  }

  /// Resolves a product name for a given order.
  String getProductName(String productId) {
    return _products
        .firstWhere(
          (Product product) => product.id == productId,
          orElse: () => Product(
            id: '',
            name: 'Unknown product',
            description: '',
            price: 0,
            stock: 0,
            category: const Category(id: '', name: 'Unknown'),
            images: const <String>[],
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        )
        .name;
  }
}
