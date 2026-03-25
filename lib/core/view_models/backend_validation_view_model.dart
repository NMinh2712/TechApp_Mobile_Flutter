import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/view_models/view_model_state.dart';

/// Placeholder for backend validation in SQLite-only mode.
class BackendValidationViewModel extends ViewModelState {
  BackendValidationViewModel();

  List<String> _logs = const <String>[];
  bool? _lastSuccess;
  DateTime? _lastRunAt;

  List<String> get logs => _logs;
  bool? get lastSuccess => _lastSuccess;
  DateTime? get lastRunAt => _lastRunAt;

  Future<void> runValidation() async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      _logs = ['SQLite-only mode: backend validation is not required.'];
      _lastSuccess = true;
      _lastRunAt = DateTime.now();
      setStateValue(ViewState.success);
    } catch (error) {
      _logs = ['Error: $error'];
      _lastSuccess = false;
      _lastRunAt = DateTime.now();
      setError('Backend validation failed: $error');
    }
  }
}
