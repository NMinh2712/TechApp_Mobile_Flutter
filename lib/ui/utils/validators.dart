/// Provides reusable form validation helpers.
class Validators {
  const Validators._();

  /// Validates that a text field is not left empty.
  static String? requiredField(String? value, {String label = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    return null;
  }

  /// Validates that the value can be parsed as a positive double.
  static String? positiveDouble(String? value, {String label = 'Value'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    final double? parsed = double.tryParse(value);
    if (parsed == null || parsed < 0) {
      return '$label must be a positive number.';
    }
    return null;
  }

  /// Validates that the value can be parsed as a non-negative integer.
  static String? nonNegativeInt(String? value, {String label = 'Value'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    final int? parsed = int.tryParse(value);
    if (parsed == null || parsed < 0) {
      return '$label must be a non-negative integer.';
    }
    return null;
  }

  /// Validates email format for user records.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required.';
    }
    final RegExp pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(value.trim())) {
      return 'Email format is invalid.';
    }
    return null;
  }
}
