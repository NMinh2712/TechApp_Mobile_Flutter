import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/list_query.dart';
import 'package:project_prm/core/models/paged_result.dart';

/// Provides helper methods shared by repository implementations.
class RepositoryHelpers {
  const RepositoryHelpers._();

  /// Applies the requested page and page size to the provided list.
  static PagedResult<T> paginate<T>(List<T> items, ListQuery<dynamic> query) {
    final int safePage = query.page < 1 ? 1 : query.page;
    final int start = (safePage - 1) * query.limit;
    final int end = start + query.limit;
    final List<T> pagedItems = items.sublist(
      start.clamp(0, items.length),
      end.clamp(0, items.length),
    );
    return PagedResult<T>(
      items: pagedItems,
      page: safePage,
      limit: query.limit,
      total: items.length,
    );
  }

  /// Returns a numeric order multiplier for the current sort direction.
  static int sortMultiplier(SortDirection direction) {
    return direction == SortDirection.ascending ? 1 : -1;
  }
}
