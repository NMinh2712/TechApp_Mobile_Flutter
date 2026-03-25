class ValidationUtils {
  static String? required(String? value) {
    if (value == null || value.isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final regex = RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+");
    if (!regex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  static String? minLength(String? value, int min) {
    if (value == null || value.length < min) {
      return 'Minimum $min characters required';
    }
    return null;
  }

  static String? nonNegativeNumber(String? value) {
    if (value == null || value.isEmpty) return 'This field is required';
    final number = double.tryParse(value);
    if (number == null || number < 0) {
      return 'Must be greater or equal to 0';
    }
    return null;
  }
}
