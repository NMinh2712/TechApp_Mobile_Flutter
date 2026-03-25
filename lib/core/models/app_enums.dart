/// Defines the supported application data sources.
enum RepositoryMode { sqlite }

/// Defines the current state for a view model operation.
enum ViewState { idle, loading, success, error }

/// Defines the supported order lifecycle states.
enum OrderStatus { pending, confirmed, shipped, delivered }

/// Defines the direction used for sorting collections.
enum SortDirection { ascending, descending }

/// Defines the fields available when sorting products.
enum ProductSortField { name, price, stock, createdAt }

/// Defines the fields available when sorting orders.
enum OrderSortField { createdAt, quantity, status }

/// Defines the fields available when sorting users.
enum UserSortField { name, orderCount, updatedAt }
