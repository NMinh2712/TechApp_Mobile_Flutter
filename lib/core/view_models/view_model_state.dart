import 'package:flutter/foundation.dart';

import 'package:project_prm/core/models/app_enums.dart';

/// Provides a shared base implementation for stateful admin view models.
abstract class ViewModelState extends ChangeNotifier {
  ViewState _state = ViewState.idle;
  String? _errorMessage;

  ViewState get state => _state;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _state == ViewState.loading;

  /// Updates the current state and notifies listeners.
  @protected
  void setStateValue(ViewState value) {
    _state = value;
    notifyListeners();
  }

  /// Stores an error message and moves the view model into the error state.
  @protected
  void setError(String message) {
    _errorMessage = message;
    _state = ViewState.error;
    notifyListeners();
  }

  /// Clears a previous error message before running a new operation.
  @protected
  void clearError() {
    _errorMessage = null;
  }
}
