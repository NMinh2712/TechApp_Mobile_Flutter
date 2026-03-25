import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Sends local notifications when important admin events such as low stock are detected.
class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Initializes local notifications for platforms supported by the plugin.
  Future<void> initialize() async {
    if (kIsWeb) {
      return;
    }

    const InitializationSettings settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      macOS: DarwinInitializationSettings(),
      windows: WindowsInitializationSettings(
        appName: 'PRM Admin',
        appUserModelId: 'project_prm_admin',
        guid: 'bf429282-f9dd-4cbf-9d6a-f73b91f8d2d4',
      ),
    );
    try {
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  /// Shows a low stock warning if notifications were initialized successfully.
  Future<void> showLowStockNotification({
    required String productName,
    required int stock,
  }) async {
    if (!_initialized) {
      return;
    }

    const NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        'low_stock_channel',
        'Low Stock Alerts',
        channelDescription:
            'Notifications about products approaching stock depletion.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(),
    );

    await _plugin.show(
      productName.hashCode,
      'Low stock alert',
      '$productName has only $stock item(s) remaining.',
      details,
    );
  }
}
