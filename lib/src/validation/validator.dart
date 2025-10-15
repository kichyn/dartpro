class ValidationResult {
  final bool isValid;
  final Map<String, List<String>> errors;

  ValidationResult._(this.isValid, this.errors);

  factory ValidationResult.success() {
    return ValidationResult._(true, {});
  }

  factory ValidationResult.failure(Map<String, List<String>> errors) {
    return ValidationResult._(false, errors);
  }

  String? getFirstError(String field) {
    final fieldErrors = errors[field];
    return fieldErrors?.isNotEmpty == true ? fieldErrors!.first : null;
  }

  List<String> getAllErrors() {
    return errors.values.expand((errors) => errors).toList();
  }
}

class ValidationRule {
  final String name;
  final bool Function(dynamic value) validator;
  final String Function(String field, dynamic value)? messageBuilder;

  ValidationRule({
    required this.name,
    required this.validator,
    this.messageBuilder,
  });

  String getMessage(String field, dynamic value) {
    if (messageBuilder != null) {
      return messageBuilder!(field, value);
    }
    return 'The $field field is invalid';
  }
}

class Validator {
  final Map<String, List<ValidationRule>> _rules = {};

  Validator field(String name, List<ValidationRule> rules) {
    _rules[name] = rules;
    return this;
  }

  ValidationResult validate(Map<String, dynamic> data) {
    final errors = <String, List<String>>{};

    for (final entry in _rules.entries) {
      final fieldName = entry.key;
      final rules = entry.value;
      final value = data[fieldName];

      for (final rule in rules) {
        if (!rule.validator(value)) {
          errors
              .putIfAbsent(fieldName, () => [])
              .add(rule.getMessage(fieldName, value));
        }
      }
    }

    return errors.isEmpty
        ? ValidationResult.success()
        : ValidationResult.failure(errors);
  }

  static ValidationRule required({String? message}) {
    return ValidationRule(
      name: 'required',
      validator: (value) => value != null && value.toString().isNotEmpty,
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field is required',
    );
  }

  static ValidationRule email({String? message}) {
    final emailRegex =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return ValidationRule(
      name: 'email',
      validator: (value) =>
          value == null || emailRegex.hasMatch(value.toString()),
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field must be a valid email address',
    );
  }

  static ValidationRule min(int minLength, {String? message}) {
    return ValidationRule(
      name: 'min',
      validator: (value) =>
          value == null || value.toString().length >= minLength,
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) =>
              'The $field field must be at least $minLength characters',
    );
  }

  static ValidationRule max(int maxLength, {String? message}) {
    return ValidationRule(
      name: 'max',
      validator: (value) =>
          value == null || value.toString().length <= maxLength,
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) =>
              'The $field field must not exceed $maxLength characters',
    );
  }

  static ValidationRule numeric({String? message}) {
    return ValidationRule(
      name: 'numeric',
      validator: (value) =>
          value == null || double.tryParse(value.toString()) != null,
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field must be a number',
    );
  }

  static ValidationRule integer({String? message}) {
    return ValidationRule(
      name: 'integer',
      validator: (value) =>
          value == null || int.tryParse(value.toString()) != null,
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field must be an integer',
    );
  }

  static ValidationRule pattern(RegExp regex, {String? message}) {
    return ValidationRule(
      name: 'pattern',
      validator: (value) => value == null || regex.hasMatch(value.toString()),
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field format is invalid',
    );
  }

  static ValidationRule oneOf(List<dynamic> allowedValues, {String? message}) {
    return ValidationRule(
      name: 'oneOf',
      validator: (value) => value == null || allowedValues.contains(value),
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) =>
              'The $field field must be one of: ${allowedValues.join(', ')}',
    );
  }

  static ValidationRule custom(bool Function(dynamic) validator,
      {String? message}) {
    return ValidationRule(
      name: 'custom',
      validator: validator,
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field is invalid',
    );
  }

  static ValidationRule password({String? message}) {
    // At least 8 characters, one uppercase, one lowercase, one digit
    final passwordRegex =
        RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[a-zA-Z\d@$!%*?&]{8,}$');
    return ValidationRule(
      name: 'password',
      validator: (value) =>
          value == null || passwordRegex.hasMatch(value.toString()),
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) =>
              'The $field field must be at least 8 characters with uppercase, lowercase, and number',
    );
  }

  static ValidationRule url({String? message}) {
    final urlRegex = RegExp(
        r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$');
    return ValidationRule(
      name: 'url',
      validator: (value) =>
          value == null || urlRegex.hasMatch(value.toString()),
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field must be a valid URL',
    );
  }

  static ValidationRule date({String? message}) {
    return ValidationRule(
      name: 'date',
      validator: (value) =>
          value == null || DateTime.tryParse(value.toString()) != null,
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field must be a valid date',
    );
  }

  static ValidationRule boolean({String? message}) {
    return ValidationRule(
      name: 'boolean',
      validator: (value) {
        if (value == null) return true;
        if (value is bool) return true;
        final str = value.toString().toLowerCase();
        return str == 'true' || str == 'false' || str == '1' || str == '0';
      },
      messageBuilder: message != null
          ? (field, value) => message
          : (field, value) => 'The $field field must be true or false',
    );
  }
}
