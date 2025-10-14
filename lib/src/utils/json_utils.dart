import 'dart:convert';

class JsonUtils {
  static String encode(dynamic object, {bool pretty = false}) {
    if (pretty) {
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(object);
    }
    return json.encode(object);
  }

  static dynamic decode(String jsonString) {
    try {
      return json.decode(jsonString);
    } catch (e) {
      throw JsonException('Invalid JSON: $e');
    }
  }

  static Map<String, dynamic> decodeMap(String jsonString) {
    final decoded = decode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw JsonException('Expected JSON object, got ${decoded.runtimeType}');
    }
    return decoded;
  }

  static List<dynamic> decodeList(String jsonString) {
    final decoded = decode(jsonString);
    if (decoded is! List) {
      throw JsonException('Expected JSON array, got ${decoded.runtimeType}');
    }
    return decoded;
  }

  static bool isValidJson(String jsonString) {
    try {
      json.decode(jsonString);
      return true;
    } catch (e) {
      return false;
    }
  }

  static Map<String, dynamic> merge(Map<String, dynamic> target, Map<String, dynamic> source) {
    final result = Map<String, dynamic>.from(target);
    
    for (final entry in source.entries) {
      if (result.containsKey(entry.key) && 
          result[entry.key] is Map<String, dynamic> && 
          entry.value is Map<String, dynamic>) {
        result[entry.key] = merge(result[entry.key], entry.value);
      } else {
        result[entry.key] = entry.value;
      }
    }
    
    return result;
  }

  static Map<String, dynamic> flatten(Map<String, dynamic> map, {String separator = '.'}) {
    final result = <String, dynamic>{};
    
    void _flatten(Map<String, dynamic> current, String prefix) {
      for (final entry in current.entries) {
        final key = prefix.isEmpty ? entry.key : '$prefix$separator${entry.key}';
        
        if (entry.value is Map<String, dynamic>) {
          _flatten(entry.value, key);
        } else {
          result[key] = entry.value;
        }
      }
    }
    
    _flatten(map, '');
    return result;
  }

  static Map<String, dynamic> unflatten(Map<String, dynamic> map, {String separator = '.'}) {
    final result = <String, dynamic>{};
    
    for (final entry in map.entries) {
      final keys = entry.key.split(separator);
      Map<String, dynamic> current = result;
      
      for (int i = 0; i < keys.length - 1; i++) {
        current[keys[i]] ??= <String, dynamic>{};
        current = current[keys[i]];
      }
      
      current[keys.last] = entry.value;
    }
    
    return result;
  }

  static dynamic getNestedValue(Map<String, dynamic> map, String path, {String separator = '.'}) {
    final keys = path.split(separator);
    dynamic current = map;
    
    for (final key in keys) {
      if (current is! Map<String, dynamic> || !current.containsKey(key)) {
        return null;
      }
      current = current[key];
    }
    
    return current;
  }

  static void setNestedValue(Map<String, dynamic> map, String path, dynamic value, {String separator = '.'}) {
    final keys = path.split(separator);
    Map<String, dynamic> current = map;
    
    for (int i = 0; i < keys.length - 1; i++) {
      current[keys[i]] ??= <String, dynamic>{};
      current = current[keys[i]];
    }
    
    current[keys.last] = value;
  }
}

class JsonException implements Exception {
  final String message;
  JsonException(this.message);
  
  @override
  String toString() => 'JsonException: $message';
}