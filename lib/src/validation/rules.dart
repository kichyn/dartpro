abstract class ValidationRule {
  String get name;
  bool validate(dynamic value, Map<String, dynamic> parameters);
  String getErrorMessage(String field, Map<String, dynamic> parameters);
}

class RequiredRule extends ValidationRule {
  @override
  String get name => 'required';

  @override
  bool validate(dynamic value, Map<String, dynamic> parameters) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is List) return value.isNotEmpty;
    if (value is Map) return value.isNotEmpty;
    return true;
  }

  @override
  String getErrorMessage(String field, Map<String, dynamic> parameters) {
    return '$field is required';
  }
}

class EmailRule extends ValidationRule {
  @override
  String get name => 'email';

  @override
  bool validate(dynamic value, Map<String, dynamic> parameters) {
    if (value == null || value is! String) return false;
    final emailRegex =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(value);
  }

  @override
  String getErrorMessage(String field, Map<String, dynamic> parameters) {
    return '$field must be a valid email address';
  }
}

class MinLengthRule extends ValidationRule {
  @override
  String get name => 'min_length';

  @override
  bool validate(dynamic value, Map<String, dynamic> parameters) {
    if (value == null) return false;
    final minLength = parameters['length'] as int? ?? 0;
    if (value is String) return value.length >= minLength;
    if (value is List) return value.length >= minLength;
    return false;
  }

  @override
  String getErrorMessage(String field, Map<String, dynamic> parameters) {
    final minLength = parameters['length'] ?? 0;
    return '$field must be at least $minLength characters long';
  }
}

class MaxLengthRule extends ValidationRule {
  @override
  String get name => 'max_length';

  @override
  bool validate(dynamic value, Map<String, dynamic> parameters) {
    if (value == null) return true;
    final maxLength = parameters['length'] as int? ?? 0;
    if (value is String) return value.length <= maxLength;
    if (value is List) return value.length <= maxLength;
    return false;
  }

  @override
  String getErrorMessage(String field, Map<String, dynamic> parameters) {
    final maxLength = parameters['length'] ?? 0;
    return '$field must not exceed $maxLength characters';
  }
}

class NumericRule extends ValidationRule {
  @override
  String get name => 'numeric';

  @override
  bool validate(dynamic value, Map<String, dynamic> parameters) {
    if (value == null) return false;
    if (value is num) return true;
    if (value is String) {
      return double.tryParse(value) != null;
    }
    return false;
  }

  @override
  String getErrorMessage(String field, Map<String, dynamic> parameters) {
    return '$field must be a number';
  }
}
