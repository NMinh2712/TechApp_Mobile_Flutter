import 'package:project_prm/core/models/app_enums.dart';

/// Captures the shared filtering, sorting and pagination inputs for lists.
class ListQuery<TField> {
  const ListQuery({
    this.search = '',
    this.page = 1,
    this.limit = 10,
    this.sortField,
    this.sortDirection = SortDirection.descending,
    this.onlyLowStock = false,
    this.categoryId,
    this.orderStatus,
    this.minDate,
    this.maxDate,
    this.onlyActiveUsers = false,
  });

  final String search;
  final int page;
  final int limit;
  final TField? sortField;
  final SortDirection sortDirection;
  final bool onlyLowStock;
  final String? categoryId;
  final OrderStatus? orderStatus;
  final DateTime? minDate;
  final DateTime? maxDate;
  final bool onlyActiveUsers;

  /// Creates a modified copy of the current query object.
  ListQuery<TField> copyWith({
    String? search,
    int? page,
    int? limit,
    TField? sortField,
    SortDirection? sortDirection,
    bool? onlyLowStock,
    String? categoryId,
    OrderStatus? orderStatus,
    DateTime? minDate,
    DateTime? maxDate,
    bool? onlyActiveUsers,
    bool clearCategoryId = false,
    bool clearOrderStatus = false,
    bool clearMinDate = false,
    bool clearMaxDate = false,
  }) {
    return ListQuery<TField>(
      search: search ?? this.search,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      sortField: sortField ?? this.sortField,
      sortDirection: sortDirection ?? this.sortDirection,
      onlyLowStock: onlyLowStock ?? this.onlyLowStock,
      categoryId: clearCategoryId ? null : categoryId ?? this.categoryId,
      orderStatus: clearOrderStatus ? null : orderStatus ?? this.orderStatus,
      minDate: clearMinDate ? null : minDate ?? this.minDate,
      maxDate: clearMaxDate ? null : maxDate ?? this.maxDate,
      onlyActiveUsers: onlyActiveUsers ?? this.onlyActiveUsers,
    );
  }
}
