import 'package:shared_preferences/shared_preferences.dart';

import 'package:project_prm/core/repositories/memory_order_repository.dart';
import 'package:project_prm/core/repositories/memory_product_repository.dart';
import 'package:project_prm/core/repositories/memory_user_repository.dart';
import 'package:project_prm/core/repositories/order_repository.dart';
import 'package:project_prm/core/repositories/product_repository.dart';
import 'package:project_prm/core/repositories/sqlite_order_repository.dart';
import 'package:project_prm/core/repositories/sqlite_product_repository.dart';
import 'package:project_prm/core/repositories/sqlite_user_repository.dart';
import 'package:project_prm/core/repositories/user_repository.dart';
import 'package:project_prm/core/services/connectivity_service.dart';
import 'package:project_prm/core/services/export_service.dart';
import 'package:project_prm/core/services/import_service.dart';
import 'package:project_prm/core/services/notification_service.dart';
import 'package:project_prm/core/services/sqlite_service.dart';

/// Collects the initialized services and repositories used throughout the application.
class AppBootstrapResult {
  AppBootstrapResult({
    required this.sharedPreferences,
    required this.connectivityService,
    required this.sqliteService,
    required this.exportService,
    required this.importService,
    required this.notificationService,
    required this.productRepository,
    required this.orderRepository,
    required this.userRepository,
  });

  final SharedPreferences sharedPreferences;
  final ConnectivityService connectivityService;
  final SQLiteService sqliteService;
  final ExportService exportService;
  final ImportService importService;
  final NotificationService notificationService;
  final IProductRepository productRepository;
  final IOrderRepository orderRepository;
  final IUserRepository userRepository;
}

/// Initializes the services required by the app and wires the repository strategy.
class AppBootstrap {
  const AppBootstrap();

  Future<AppBootstrapResult> initialize() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final ConnectivityService connectivityService = ConnectivityService();
    final SQLiteService sqliteService = SQLiteService();
    final ExportService exportService = const ExportService();
    final ImportService importService = const ImportService();
    final NotificationService notificationService = NotificationService();

    await connectivityService.initialize();
    await notificationService.initialize();

    await sqliteService.database;
    final sqliteProductRepository = SQLiteProductRepository(sqliteService);
    final sqliteOrderRepository = SQLiteOrderRepository(sqliteService);
    final sqliteUserRepository = SQLiteUserRepository(sqliteService);

    return AppBootstrapResult(
      sharedPreferences: preferences,
      connectivityService: connectivityService,
      sqliteService: sqliteService,
      exportService: exportService,
      importService: importService,
      notificationService: notificationService,
      productRepository: sqliteProductRepository,
      orderRepository: sqliteOrderRepository,
      userRepository: sqliteUserRepository,
    );
  }
}
