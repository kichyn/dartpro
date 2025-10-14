import 'logger.dart';

abstract class LogFormatter {
  String format(LogEntry entry);
}

class SimpleLogFormatter implements LogFormatter {
  @override
  String format(LogEntry entry) {
    final timestamp = entry.timestamp.toIso8601String();
    final level = entry.level.name.toUpperCase().padRight(5);
    return '[$timestamp] $level: ${entry.message}';
  }
}

class JsonLogFormatter implements LogFormatter {
  @override
  String format(LogEntry entry) {
    final json = {
      'timestamp': entry.timestamp.toIso8601String(),
      'level': entry.level.name,
      'message': entry.message,
      'context': entry.context,
    };
    
    if (entry.stackTrace != null) {
      json['stack_trace'] = entry.stackTrace.toString();
    }
    
    return _jsonEncode(json);
  }

  String _jsonEncode(Map<String, dynamic> json) {
    // Simple JSON encoding - in production you'd use dart:convert
    final buffer = StringBuffer('{');
    final entries = json.entries.where((e) => e.value != null);
    
    for (int i = 0; i < entries.length; i++) {
      final entry = entries.elementAt(i);
      if (i > 0) buffer.write(',');
      
      buffer.write('"${entry.key}":');
      
      if (entry.value is String) {
        buffer.write('"${_escapeString(entry.value)}"');
      } else if (entry.value is Map) {
        buffer.write(_jsonEncode(entry.value));
      } else {
        buffer.write(entry.value.toString());
      }
    }
    
    buffer.write('}');
    return buffer.toString();
  }

  String _escapeString(String str) {
    return str
        .replaceAll('\\', '\\\\')
        .replaceAll('"', '\\"')
        .replaceAll('\n', '\\n')
        .replaceAll('\r', '\\r')
        .replaceAll('\t', '\\t');
  }
}

class ColoredLogFormatter implements LogFormatter {
  static const String _reset = '\x1B[0m';
  static const String _red = '\x1B[31m';
  static const String _yellow = '\x1B[33m';
  static const String _blue = '\x1B[34m';
  static const String _green = '\x1B[32m';
  static const String _gray = '\x1B[90m';

  @override
  String format(LogEntry entry) {
    final timestamp = _gray + entry.timestamp.toIso8601String() + _reset;
    final level = _getLevelColor(entry.level) + entry.level.name.toUpperCase().padRight(5) + _reset;
    final message = entry.message;
    
    return '[$timestamp] $level: $message';
  }

  String _getLevelColor(LogLevel level) {
    switch (level) {
      case LogLevel.error:
        return _red;
      case LogLevel.warn:
        return _yellow;
      case LogLevel.debug:
        return _green;
      case LogLevel.info:
        return _blue;
      case LogLevel.fatal:
        return _red;
    }
  }
}