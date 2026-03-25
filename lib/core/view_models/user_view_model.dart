import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/repositories/user_repository.dart';
import 'package:project_prm/core/view_models/view_model_state.dart';

/// Coordinates user CRUD and filtering behavior.
class UserViewModel extends ViewModelState {
  UserViewModel({required IUserRepository repository})
    : _repository = repository;

  final IUserRepository _repository;

  ListQuery<dynamic> _query = const ListQuery<dynamic>(
    sortField: UserSortField.updatedAt,
    limit: 8,
  );
  PagedResult<AppUser> _result = const PagedResult<AppUser>(
    items: <AppUser>[],
    page: 1,
    limit: 8,
    total: 0,
  );

  List<AppUser> get users => _result.items;
  ListQuery<dynamic> get query => _query;
  bool get hasNextPage => _result.hasNextPage;

  /// Loads a single user by identifier for the detail screen.
  Future<AppUser?> getUserById(String id) {
    return _repository.getUserById(id);
  }

  /// Loads users using the current query.
  Future<void> loadUsers({bool refresh = false}) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      if (refresh) {
        _query = _query.copyWith(page: 1);
      }
      _result = await _repository.getUsers(_query);
      setStateValue(ViewState.success);
    } catch (error) {
      setError('Unable to load users: $error');
    }
  }

  /// Updates the search term and reloads the list.
  Future<void> search(String value) async {
    _query = _query.copyWith(search: value, page: 1);
    await loadUsers();
  }

  /// Filters users to those with order activity when enabled.
  Future<void> setActiveUsersOnly(bool enabled) async {
    _query = _query.copyWith(page: 1, onlyActiveUsers: enabled);
    await loadUsers();
  }

  /// Changes the current page for the user list.
  Future<void> changePage(int page) async {
    _query = _query.copyWith(page: page);
    await loadUsers();
  }

  /// Creates or updates a user record.
  Future<void> saveUser(AppUser user) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      if (user.id.isEmpty) {
        await _repository.createUser(user);
      } else {
        await _repository.updateUser(user);
      }
      await loadUsers(refresh: true);
    } catch (error) {
      setError('Unable to save user: $error');
    }
  }

  /// Deletes a user and refreshes the list.
  Future<void> deleteUser(String id) async {
    clearError();
    setStateValue(ViewState.loading);
    try {
      await _repository.deleteUser(id);
      await loadUsers(refresh: true);
    } catch (error) {
      setError('Unable to delete user: $error');
    }
  }
}
