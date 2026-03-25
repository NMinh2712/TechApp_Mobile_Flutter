import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/services/connectivity_service.dart';
import 'package:project_prm/core/view_models/settings_view_model.dart';
import 'package:project_prm/ui/routes/app_routes.dart';
import 'package:project_prm/ui/screens/analytics_screen.dart';
import 'package:project_prm/ui/screens/dashboard_screen.dart';
import 'package:project_prm/ui/screens/order_detail_screen.dart';
import 'package:project_prm/ui/screens/order_list_screen.dart';
import 'package:project_prm/ui/screens/product_detail_screen.dart';
import 'package:project_prm/ui/screens/product_list_screen.dart';
import 'package:project_prm/ui/screens/user_detail_screen.dart';
import 'package:project_prm/ui/screens/user_list_screen.dart';
import 'package:project_prm/ui/widgets/admin_scaffold.dart';

/// Stores the current named route and optional entity identifier.
class AppRouteConfiguration {
  const AppRouteConfiguration({required this.route, this.id});

  final String route;
  final String? id;
}

/// Parses incoming route information into app route configuration objects.
class AppRouteInformationParser
    extends RouteInformationParser<AppRouteConfiguration> {
  @override
  /// Parses route information into a typed route configuration.
  Future<AppRouteConfiguration> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final Uri uri = Uri.parse(routeInformation.uri.toString());
    final List<String> segments = uri.pathSegments;
    if (segments.isEmpty) {
      return const AppRouteConfiguration(route: AppRoutes.dashboard);
    }

    final String root = '/${segments.first}';
    if (segments.length >= 2 && segments[1] == 'detail') {
      return AppRouteConfiguration(
        route: '$root/detail',
        id: uri.queryParameters['id'],
      );
    }
    return AppRouteConfiguration(route: root);
  }

  @override
  /// Converts a typed route configuration back into route information.
  RouteInformation restoreRouteInformation(
    AppRouteConfiguration configuration,
  ) {
    final Uri uri = Uri(
      path: configuration.route,
      queryParameters: configuration.id == null
          ? null
          : <String, String>{'id': configuration.id!},
    );
    return RouteInformation(uri: uri);
  }
}

/// Drives Navigator 2.0 routing for the admin application.
class AppRouterDelegate extends RouterDelegate<AppRouteConfiguration>
    with
        ChangeNotifier,
        PopNavigatorRouterDelegateMixin<AppRouteConfiguration> {
  AppRouterDelegate();

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  String _route = AppRoutes.dashboard;
  String? _selectedId;

  @override
  /// Returns the currently selected route state.
  AppRouteConfiguration get currentConfiguration =>
      AppRouteConfiguration(route: _route, id: _selectedId);

  /// Navigates to a top-level route and clears any selected detail id.
  void go(String route) {
    _route = route;
    _selectedId = null;
    notifyListeners();
  }

  /// Opens a product detail screen, optionally for a specific product id.
  void openProductDetail(String? id) {
    _route = AppRoutes.productDetail;
    _selectedId = id;
    notifyListeners();
  }

  /// Opens an order detail screen, optionally for a specific order id.
  void openOrderDetail(String? id) {
    _route = AppRoutes.orderDetail;
    _selectedId = id;
    notifyListeners();
  }

  /// Opens a user detail screen, optionally for a specific user id.
  void openUserDetail(String? id) {
    _route = AppRoutes.userDetail;
    _selectedId = id;
    notifyListeners();
  }

  /// Returns to the appropriate list route from a detail route.
  void backToList() {
    switch (_route) {
      case AppRoutes.productDetail:
        go(AppRoutes.products);
      case AppRoutes.orderDetail:
        go(AppRoutes.orders);
      case AppRoutes.userDetail:
        go(AppRoutes.users);
      default:
        go(AppRoutes.dashboard);
    }
  }

  @override
  /// Handles route state restoration from external route information.
  Future<void> setNewRoutePath(AppRouteConfiguration configuration) async {
    _route = configuration.route;
    _selectedId = configuration.id;
  }

  @override
  /// Builds the routed application content inside the shared admin shell.
  Widget build(BuildContext context) {
    return Consumer2<SettingsViewModel, ConnectivityService>(
      builder:
          (
            BuildContext context,
            SettingsViewModel settings,
            ConnectivityService connectivity,
            _,
          ) {
            return Navigator(
              key: navigatorKey,
              pages: <Page<void>>[
                MaterialPage<void>(
                  child: AdminScaffold(
                    currentRoute: _activeNavigationRoute(_route),
                    onNavigate: go,
                    onToggleTheme: settings.toggleTheme,
                    themeMode: settings.themeMode,
                    isOnline: connectivity.isOnline,
                    child: _buildScreen(),
                  ),
                ),
              ],
              onDidRemovePage: (Page<Object?> page) {
                backToList();
              },
            );
          },
    );
  }

  String _activeNavigationRoute(String route) {
    if (route == AppRoutes.productDetail) {
      return AppRoutes.products;
    }
    if (route == AppRoutes.orderDetail) {
      return AppRoutes.orders;
    }
    if (route == AppRoutes.userDetail) {
      return AppRoutes.users;
    }
    return route;
  }

  Widget _buildScreen() {
    switch (_route) {
      case AppRoutes.dashboard:
        return const DashboardScreen();
      case AppRoutes.products:
        return ProductListScreen(onOpenDetail: openProductDetail);
      case AppRoutes.productDetail:
        return ProductDetailScreen(productId: _selectedId, onBack: backToList);
      case AppRoutes.orders:
        return OrderListScreen(onOpenDetail: openOrderDetail);
      case AppRoutes.orderDetail:
        return OrderDetailScreen(orderId: _selectedId, onBack: backToList);
      case AppRoutes.users:
        return UserListScreen(onOpenDetail: openUserDetail);
      case AppRoutes.userDetail:
        return UserDetailScreen(userId: _selectedId, onBack: backToList);
      case AppRoutes.analytics:
        return const AnalyticsScreen();
      default:
        return const DashboardScreen();
    }
  }
}
