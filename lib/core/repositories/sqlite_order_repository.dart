import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/paged_result.dart';
import 'package:project_prm/core/repositories/order_repository.dart';
import 'package:project_prm/core/repositories/repository_helpers.dart';
import 'package:project_prm/core/services/sqlite_service.dart';

/// Stores and reads order records from SQLite for offline mode.
class SQLiteOrderRepository implements IOrderRepository {
  SQLiteOrderRepository(this._sqliteService);

  final SQLiteService _sqliteService;
  final Uuid _uuid = const Uuid();

  @override
  /// Fetches orders from SQLite and applies filters in memory.
  Future<PagedResult<OrderRecord>> getOrders(ListQuery<dynamic> query) async {
    final Database db = await _sqliteService.database;
    final List<Map<String, Object?>> rows = await db.query('orders');
    final List<OrderRecord> orders = rows.map((Map<String, Object?> row) {
      return OrderRecord.fromMap(Map<String, dynamic>.from(row));
    }).toList();

    final Iterable<OrderRecord> filtered = orders.where((OrderRecord order) {
      final bool matchesSearch =
          query.search.isEmpty ||
          order.id.toLowerCase().contains(query.search.toLowerCase()) ||
          order.userId.toLowerCase().contains(query.search.toLowerCase()) ||
          order.productId.toLowerCase().contains(query.search.toLowerCase());
      final bool matchesStatus =
          query.orderStatus == null || order.status == query.orderStatus;
      final bool matchesMinDate =
          query.minDate == null || !order.createdAt.isBefore(query.minDate!);
      final bool matchesMaxDate =
          query.maxDate == null || !order.createdAt.isAfter(query.maxDate!);
      return matchesSearch && matchesStatus && matchesMinDate && matchesMaxDate;
    });

    final List<OrderRecord> result = filtered.toList()
      ..sort((OrderRecord first, OrderRecord second) {
        final int multiplier = RepositoryHelpers.sortMultiplier(
          query.sortDirection,
        );
        switch (query.sortField as OrderSortField? ??
            OrderSortField.createdAt) {
          case OrderSortField.createdAt:
            return first.createdAt.compareTo(second.createdAt) * multiplier;
          case OrderSortField.quantity:
            return first.quantity.compareTo(second.quantity) * multiplier;
          case OrderSortField.status:
            return first.status.index.compareTo(second.status.index) *
                multiplier;
        }
      });

    return RepositoryHelpers.paginate<OrderRecord>(result, query);
  }

  @override
  /// Fetches a single order by identifier from SQLite.
  Future<OrderRecord?> getOrderById(String id) async {
    final Database db = await _sqliteService.database;
    final List<Map<String, Object?>> rows = await db.query(
      'orders',
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return OrderRecord.fromMap(Map<String, dynamic>.from(rows.first));
  }

  @override
  /// Inserts a new order into SQLite.
  Future<OrderRecord> createOrder(OrderRecord order) async {
    final Database db = await _sqliteService.database;
    final DateTime now = DateTime.now();
    final OrderRecord newOrder = order.copyWith(
      id: order.id.isEmpty ? _uuid.v4() : order.id,
      updatedAt: now,
    );
    await db.insert(
      'orders',
      newOrder.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return newOrder;
  }

  @override
  /// Updates an existing order in SQLite.
  Future<OrderRecord> updateOrder(OrderRecord order) async {
    final Database db = await _sqliteService.database;
    final OrderRecord updated = order.copyWith(updatedAt: DateTime.now());
    await db.update(
      'orders',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: <Object>[updated.id],
    );
    return updated;
  }

  @override
  /// Deletes an order from SQLite.
  Future<void> deleteOrder(String id) async {
    final Database db = await _sqliteService.database;
    await db.delete('orders', where: 'id = ?', whereArgs: <Object>[id]);
  }

  @override
  /// Replaces all SQLite orders with a synchronized copy.
  Future<void> replaceAll(List<OrderRecord> orders) async {
    final Database db = await _sqliteService.database;
    await db.transaction((Transaction transaction) async {
      await transaction.delete('orders');
      for (final OrderRecord order in orders) {
        await transaction.insert('orders', order.toMap());
      }
    });
  }
}
