import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Tracks the current connectivity state used to decide between online and offline repositories.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isOnline = true;

  bool get isOnline => _isOnline;

  /// Starts listening for connectivity changes.
  Future<void> initialize() async {
    final List<ConnectivityResult> result = await _connectivity
        .checkConnectivity();
    _isOnline = !result.contains(ConnectivityResult.none);
    _subscription = _connectivity.onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      _isOnline = !results.contains(ConnectivityResult.none);
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  /// Releases the connectivity subscription when the app disposes the service.
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
