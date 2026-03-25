import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';

/// Defines the contract used by the UI to manage users without depending on a data source.
abstract class IUserRepository {
  /// Fetches a paginated list of users using the provided filters.
  Future<PagedResult<AppUser>> getUsers(ListQuery<dynamic> query);

  /// Loads a single user by its identifier.
  Future<AppUser?> getUserById(String id);

  /// Creates a new user record.
  Future<AppUser> createUser(AppUser user);

  /// Updates an existing user record.
  Future<AppUser> updateUser(AppUser user);

  /// Deletes a user by its identifier.
  Future<void> deleteUser(String id);

  /// Replaces the local cache with the provided list of users.
  Future<void> replaceAll(List<AppUser> users);
}
