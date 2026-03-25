import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/repositories/repository_helpers.dart';
import 'package:project_prm/core/repositories/user_repository.dart';
import 'package:project_prm/core/services/sqlite_service.dart';

/// Stores and reads user records from SQLite for offline mode.
class SQLiteUserRepository implements IUserRepository {
  SQLiteUserRepository(this._sqliteService);

  final SQLiteService _sqliteService;
  final Uuid _uuid = const Uuid();

  @override
  /// Fetches users from SQLite and applies filter logic in memory.
  Future<PagedResult<AppUser>> getUsers(ListQuery<dynamic> query) async {
    final Database db = await _sqliteService.database;
    final List<Map<String, Object?>> rows = await db.query('users');
    final List<AppUser> users = rows.map((Map<String, Object?> row) {
      return AppUser.fromMap(Map<String, dynamic>.from(row));
    }).toList();

    final Iterable<AppUser> filtered = users.where((AppUser user) {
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
  /// Fetches a single user by identifier from SQLite.
  Future<AppUser?> getUserById(String id) async {
    final Database db = await _sqliteService.database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return AppUser.fromMap(Map<String, dynamic>.from(rows.first));
  }

  @override
  /// Inserts a user record into SQLite.
  Future<AppUser> createUser(AppUser user) async {
    final Database db = await _sqliteService.database;
    final DateTime now = DateTime.now();
    final AppUser newUser = user.copyWith(
      id: user.id.isEmpty ? _uuid.v4() : user.id,
      updatedAt: now,
    );
    await db.insert(
      'users',
      newUser.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return newUser;
  }

  @override
  /// Updates a user record in SQLite.
  Future<AppUser> updateUser(AppUser user) async {
    final Database db = await _sqliteService.database;
    final AppUser updated = user.copyWith(updatedAt: DateTime.now());
    await db.update(
      'users',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: <Object>[updated.id],
    );
    return updated;
  }

  @override
  /// Deletes a user record from SQLite.
  Future<void> deleteUser(String id) async {
    final Database db = await _sqliteService.database;
    await db.delete('users', where: 'id = ?', whereArgs: <Object>[id]);
  }

  @override
  /// Replaces all SQLite user rows with a fresh synchronized copy.
  Future<void> replaceAll(List<AppUser> users) async {
    final Database db = await _sqliteService.database;
    await db.transaction((Transaction transaction) async {
      await transaction.delete('users');
      for (final AppUser user in users) {
        await transaction.insert('users', user.toMap());
      }
    });
  }
}
