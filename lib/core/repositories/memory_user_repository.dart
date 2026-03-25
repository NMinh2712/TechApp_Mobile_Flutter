import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/repositories/repository_helpers.dart';
import 'package:project_prm/core/repositories/user_repository.dart';
import 'package:project_prm/core/services/in_memory_store.dart';

/// Stores user data in memory for web/testing environments where SQLite is unavailable.
class MemoryUserRepository implements IUserRepository {
  MemoryUserRepository(this._store);

  final InMemoryStore _store;
  final Uuid _uuid = const Uuid();

  @override
  Future<PagedResult<AppUser>> getUsers(ListQuery<dynamic> query) async {
    final Iterable<AppUser> filtered = _store.users.where((AppUser user) {
      final String normalizedQuery = query.search.toLowerCase();
      final bool matchesSearch =
          normalizedQuery.isEmpty ||
          user.name.toLowerCase().contains(normalizedQuery) ||
          user.email.toLowerCase().contains(normalizedQuery) ||
          user.phone.toLowerCase().contains(normalizedQuery);
      final bool matchesActivity =
          !query.onlyActiveUsers || user.orderCount > 0;
      return matchesSearch && matchesActivity;
    });

    final List<AppUser> result = filtered.toList()
      ..sort((AppUser first, AppUser second) {
        final int multiplier = RepositoryHelpers.sortMultiplier(
          query.sortDirection,
        );
        switch (query.sortField as UserSortField? ?? UserSortField.updatedAt) {
          case UserSortField.name:
            return first.name.compareTo(second.name) * multiplier;
          case UserSortField.orderCount:
            return first.orderCount.compareTo(second.orderCount) * multiplier;
          case UserSortField.updatedAt:
            return first.updatedAt.compareTo(second.updatedAt) * multiplier;
        }
      });
    return RepositoryHelpers.paginate<AppUser>(result, query);
  }

  @override
  Future<AppUser?> getUserById(String id) async {
    try {
      return _store.users.firstWhere((AppUser user) => user.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AppUser> createUser(AppUser user) async {
    final AppUser saved = user.copyWith(
      id: user.id.isEmpty ? _uuid.v4() : user.id,
      updatedAt: DateTime.now(),
    );
    _store.users.add(saved);
    return saved;
  }

  @override
  Future<AppUser> updateUser(AppUser user) async {
    final int index = _store.users.indexWhere(
      (AppUser item) => item.id == user.id,
    );
    final AppUser updated = user.copyWith(updatedAt: DateTime.now());
    if (index >= 0) {
      _store.users[index] = updated;
    }
    return updated;
  }

  @override
  Future<void> deleteUser(String id) async {
    _store.users.removeWhere((AppUser user) => user.id == id);
  }

  @override
  Future<void> replaceAll(List<AppUser> users) async {
    _store.users
      ..clear()
      ..addAll(users);
  }
}
