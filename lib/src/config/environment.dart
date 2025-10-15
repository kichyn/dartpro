import 'dart:io';

enum Environment {
  development,
  testing,
  staging,
  production,
}

class EnvironmentManager {
  static Environment? _current;
  static final Map<String, String> _variables = {};

  static Environment get current {
    _current ??= _detectEnvironment();
    return _current!;
  }

  static void setCurrent(Environment env) {
    _current = env;
  }

  static Environment _detectEnvironment() {
    final envString = Platform.environment['DART_ENV'] ??
        Platform.environment['NODE_ENV'] ??
        'development';

    switch (envString.toLowerCase()) {
      case 'production':
      case 'prod':
        return Environment.production;
      case 'staging':
      case 'stage':
        return Environment.staging;
      case 'testing':
      case 'test':
        return Environment.testing;
      default:
        return Environment.development;
    }
  }

  static bool get isDevelopment => current == Environment.development;
  static bool get isTesting => current == Environment.testing;
  static bool get isStaging => current == Environment.staging;
  static bool get isProduction => current == Environment.production;

  static String? get(String key, [String? defaultValue]) {
    return _variables[key] ?? Platform.environment[key] ?? defaultValue;
  }

  static void set(String key, String value) {
    _variables[key] = value;
  }

  static String require(String key) {
    final value = get(key);
    if (value == null || value.isEmpty) {
      throw EnvironmentException(
          'Required environment variable $key is not set');
    }
    return value;
  }

  static int getInt(String key, [int? defaultValue]) {
    final value = get(key);
    if (value == null) return defaultValue ?? 0;
    return int.tryParse(value) ?? defaultValue ?? 0;
  }

  static bool getBool(String key, [bool defaultValue = false]) {
    final value = get(key);
    if (value == null) return defaultValue;
    return value.toLowerCase() == 'true' || value == '1';
  }

  static List<String> getList(String key, [List<String>? defaultValue]) {
    final value = get(key);
    if (value == null || value.isEmpty) return defaultValue ?? [];
    return value.split(',').map((s) => s.trim()).toList();
  }

  static void loadFromFile(String filePath) {
    try {
      final file = File(filePath);
      if (!file.existsSync()) return;

      final lines = file.readAsLinesSync();
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith('#')) continue;

        final parts = trimmed.split('=');
        if (parts.length >= 2) {
          final key = parts[0].trim();
          final value = parts.sublist(1).join('=').trim();
          _variables[key] = _unquote(value);
        }
      }
    } catch (e) {
      throw EnvironmentException(
          'Failed to load environment file $filePath: $e');
    }
  }

  static String _unquote(String value) {
    if ((value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))) {
      return value.substring(1, value.length - 1);
    }
    return value;
  }

  static Map<String, String> get all => Map.unmodifiable({
        ...Platform.environment,
        ..._variables,
      });
}

class EnvironmentException implements Exception {
  final String message;
  EnvironmentException(this.message);

  @override
  String toString() => 'EnvironmentException: $message';
}
