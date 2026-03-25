import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/repositories/user_repository.dart';
import 'package:project_prm/core/services/connectivity_service.dart';

/// Chooses between Firebase and SQLite user repositories while keeping both stores synchronized.
class SwitchingUserRepository implements IUserRepository {
  SwitchingUserRepository({
    required ConnectivityService connectivityService,
    required IUserRepository firebaseRepository,
    required IUserRepository sqliteRepository,
    required bool firebaseEnabled,
  }) : _connectivityService = connectivityService,
       _firebaseRepository = firebaseRepository,
       _sqliteRepository = sqliteRepository,
       _firebaseEnabled = firebaseEnabled;

  final ConnectivityService _connectivityService;
  final IUserRepository _firebaseRepository;
  final IUserRepository _sqliteRepository;
  final bool _firebaseEnabled;

  bool get _canUseFirebase => _firebaseEnabled && _connectivityService.isOnline;

  @override
  /// Fetches users from Firebase when possible and refreshes the local cache for offline use.
  Future<PagedResult<AppUser>> getUsers(ListQuery<dynamic> query) async {
    if (_canUseFirebase) {
      try {
        final PagedResult<AppUser> result = await _firebaseRepository.getUsers(
          query.copyWith(page: 1, limit: 1000),
        );
        await _sqliteRepository.replaceAll(result.items);
        return _sqliteRepository.getUsers(query);
      } catch (_) {
        return _sqliteRepository.getUsers(query);
      }
    }
    return _sqliteRepository.getUsers(query);
  }

  @override
  /// Loads a single user using the best currently available source.
  Future<AppUser?> getUserById(String id) async {
    if (_canUseFirebase) {
      try {
        final AppUser? user = await _firebaseRepository.getUserById(id);
        if (user != null) {
          final PagedResult<AppUser> cached = await _sqliteRepository.getUsers(
            const ListQuery<dynamic>(page: 1, limit: 1000),
          );
          final List<AppUser> users =
              cached.items.where((AppUser item) => item.id != id).toList()
                ..add(user);
          await _sqliteRepository.replaceAll(users);
        }
        return user ?? _sqliteRepository.getUserById(id);
      } catch (_) {
        return _sqliteRepository.getUserById(id);
      }
    }
    return _sqliteRepository.getUserById(id);
  }

  @override
  /// Creates a user in the preferred source and persists it locally for offline continuity.
  Future<AppUser> createUser(AppUser user) async {
    AppUser saved = await _sqliteRepository.createUser(user);
    if (_canUseFirebase) {
      try {
        saved = await _firebaseRepository.createUser(saved);
        await _sqliteRepository.updateUser(saved);
      } catch (_) {
        return saved;
      }
    }
    return saved;
  }

  @override
  /// Updates a user in the preferred source and refreshes the local cache.
  Future<AppUser> updateUser(AppUser user) async {
    AppUser updated = await _sqliteRepository.updateUser(user);
    if (_canUseFirebase) {
      try {
        updated = await _firebaseRepository.updateUser(updated);
        await _sqliteRepository.updateUser(updated);
      } catch (_) {
        return updated;
      }
    }
    return updated;
  }

  @override
  /// Deletes a user from both repositories whenever possible.
  Future<void> deleteUser(String id) async {
    await _sqliteRepository.deleteUser(id);
    if (_canUseFirebase) {
      try {
        await _firebaseRepository.deleteUser(id);
      } catch (_) {
        return;
      }
    }
  }

  @override
  /// Replaces all users in the local cache and remote source when available.
  Future<void> replaceAll(List<AppUser> users) async {
    await _sqliteRepository.replaceAll(users);
    if (_canUseFirebase) {
      await _firebaseRepository.replaceAll(users);
    }
  }
}
