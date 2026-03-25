import 'package:intl/intl.dart';

import 'package:project_prm/core/models/app_enums.dart';

/// Formats values for display in cards, tables and detail screens.
class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    symbol: '4',
    decimalDigits: 2,
  );
  static final DateFormat _dateFormatter = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTimeFormatter = DateFormat('dd/MM/yyyy HH:mm');

  /// Formats a currency amount for the UI.
  static String currency(num value) => _currencyFormatter.format(value);

  /// Formats a calendar date for the UI.
  static String date(DateTime value) => _dateFormatter.format(value);

  /// Formats a date-time value for the UI.
  static String dateTime(DateTime value) => _dateTimeFormatter.format(value);

  /// Converts the enum into a readable label.
  static String status(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }
}
