/// Stores a paginated result set with metadata used by list screens.
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<T> items;
  final int page;
  final int limit;
  final int total;

  /// Returns whether another page can be requested.
  bool get hasNextPage => page * limit < total;
}
