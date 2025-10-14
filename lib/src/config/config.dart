import 'dart:io';
import 'dart:convert';
import 'package:yaml/yaml.dart';

class ConfigManager {
  Map<String, dynamic> _config = {};
  Map<String, String> _env = {};

  Future<void> load([String? configPath]) async {
    await _loadEnvironment();
    await _loadConfigFile(configPath ?? 'config.yaml');
  }

  Future<void> _loadEnvironment() async {
    _env = Map<String, String>.from(Platform.environment);
  }

  Future<void> _loadConfigFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        final content = await file.readAsString();
        
        if (path.endsWith('.yaml') || path.endsWith('.yml')) {
          final yaml = loadYaml(content);
          _config = _convertYamlToMap(yaml);
        } else if (path.endsWith('.json')) {
          _config = jsonDecode(content);
        }
      }
    } catch (e) {
      print('Warning: Could not load config file: $e');
    }
  }

  Map<String, dynamic> _convertYamlToMap(dynamic yaml) {
    if (yaml is YamlMap) {
      return yaml.cast<String, dynamic>();
    } else if (yaml is Map) {
      return Map<String, dynamic>.from(yaml);
    }
    return {};
  }

  T get<T>(String key, {T? defaultValue}) {
    // Check environment variables first (with uppercase and underscores)
    final envKey = key.toUpperCase().replaceAll('.', '_');
    final envValue = _env[envKey];
    
    if (envValue != null) {
      return _convertValue<T>(envValue, defaultValue);
    }

    // Check config file
    final configValue = _getNestedValue(_config, key);
    if (configValue != null) {
      return _convertValue<T>(configValue, defaultValue);
    }

    if (defaultValue != null) {
      return defaultValue;
    }

    throw ArgumentError('Configuration key "$key" not found');
  }

  T? tryGet<T>(String key, {T? defaultValue}) {
    try {
      return get<T>(key, defaultValue: defaultValue);
    } catch (e) {
      return defaultValue;
    }
  }

  bool has(String key) {
    final envKey = key.toUpperCase().replaceAll('.', '_');
    return _env.containsKey(envKey) || _getNestedValue(_config, key) != null;
  }

  void set(String key, dynamic value) {
    _setNestedValue(_config, key, value);
  }

  String getString(String key, {String? defaultValue}) {
    return get<String>(key, defaultValue: defaultValue);
  }

  int getInt(String key, {int? defaultValue}) {
    return get<int>(key, defaultValue: defaultValue);
  }

  double getDouble(String key, {double? defaultValue}) {
    return get<double>(key, defaultValue: defaultValue);
  }

  bool getBool(String key, {bool? defaultValue}) {
    return get<bool>(key, defaultValue: defaultValue);
  }

  List<T> getList<T>(String key, {List<T>? defaultValue}) {
    final value = _getNestedValue(_config, key) ?? defaultValue;
    if (value is List) {
      return value.cast<T>();
    }
    throw ArgumentError('Configuration key "$key" is not a list');
  }

  Map<String, T> getMap<T>(String key, {Map<String, T>? defaultValue}) {
    final value = _getNestedValue(_config, key) ?? defaultValue;
    if (value is Map) {
      return value.cast<String, T>();
    }
    throw ArgumentError('Configuration key "$key" is not a map');
  }

  dynamic _getNestedValue(Map<String, dynamic> map, String key) {
    final parts = key.split('.');
    dynamic current = map;
    
    for (final part in parts) {
      if (current is Map<String, dynamic> && current.containsKey(part)) {
        current = current[part];
      } else {
        return null;
      }
    }
    
    return current;
  }

  void _setNestedValue(Map<String, dynamic> map, String key, dynamic value) {
    final parts = key.split('.');
    Map<String, dynamic> current = map;
    
    for (int i = 0; i < parts.length - 1; i++) {
      final part = parts[i];
      current[part] ??= <String, dynamic>{};
      current = current[part] as Map<String, dynamic>;
    }
    
    current[parts.last] = value;
  }

  T _convertValue<T>(dynamic value, T? defaultValue) {
    if (value == null) return defaultValue!;
    
    if (T == String) return value.toString() as T;
    if (T == int) return int.parse(value.toString()) as T;
    if (T == double) return double.parse(value.toString()) as T;
    if (T == bool) {
      final str = value.toString().toLowerCase();
      return (str == 'true' || str == '1') as T;
    }
    
    return value as T;
  }

  Map<String, dynamic> get all => Map<String, dynamic>.from(_config);
  Map<String, String> get environment => Map<String, String>.from(_env);
}