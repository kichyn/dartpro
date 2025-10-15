import 'dart:io';
import 'dart:convert';

enum LogLevel {
  debug(0),
  info(1),
  warn(2),
  error(3),
  fatal(4);

  const LogLevel(this.level);
  final int level;
}

class LogEntry {
  final DateTime timestamp;
  final LogLevel level;
  final String message;
  final Map<String, dynamic>? context;
  final String? stackTrace;

  LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
    this.context,
    this.stackTrace,
  });

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'level': level.name,
      'message': message,
      if (context != null) 'context': context,
      if (stackTrace != null) 'stack_trace': stackTrace,
    };
  }
}

abstract class LogOutput {
  Future<void> write(LogEntry entry);
  Future<void> close();
}

class ConsoleOutput implements LogOutput {
  @override
  Future<void> write(LogEntry entry) async {
    final color = _getColorForLevel(entry.level);
    final reset = '\x1B[0m';
    final timestamp = entry.timestamp.toString().substring(0, 19);

    print(
        '$color[$timestamp] ${entry.level.name.toUpperCase()}: ${entry.message}$reset');

    if (entry.context != null && entry.context!.isNotEmpty) {
      print('$color  Context: ${jsonEncode(entry.context)}$reset');
    }

    if (entry.stackTrace != null) {
      print('$color  Stack: ${entry.stackTrace}$reset');
    }
  }

  String _getColorForLevel(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return '\x1B[36m'; // Cyan
      case LogLevel.info:
        return '\x1B[32m'; // Green
      case LogLevel.warn:
        return '\x1B[33m'; // Yellow
      case LogLevel.error:
        return '\x1B[31m'; // Red
      case LogLevel.fatal:
        return '\x1B[35m'; // Magenta
    }
  }

  @override
  Future<void> close() async {}
}

class FileOutput implements LogOutput {
  final String filepath;
  IOSink? _sink;

  FileOutput(this.filepath);

  Future<void> _ensureOpen() async {
    _sink ??= File(filepath).openWrite(mode: FileMode.append);
  }

  @override
  Future<void> write(LogEntry entry) async {
    await _ensureOpen();
    _sink!.writeln(jsonEncode(entry.toJson()));
    await _sink!.flush();
  }

  @override
  Future<void> close() async {
    await _sink?.close();
    _sink = null;
  }
}

class Logger {
  final List<LogOutput> _outputs = [];
  LogLevel _minLevel = LogLevel.info;
  bool _isProduction = false;

  Logger() {
    _outputs.add(ConsoleOutput());
  }

  void addOutput(LogOutput output) {
    _outputs.add(output);
  }

  void setMinLevel(LogLevel level) {
    _minLevel = level;
  }

  void setProduction(bool isProduction) {
    _isProduction = isProduction;
    _minLevel = isProduction ? LogLevel.info : LogLevel.debug;
  }

  void debug(String message, {Map<String, dynamic>? context}) {
    _log(LogLevel.debug, message, context: context);
  }

  void info(String message, {Map<String, dynamic>? context}) {
    _log(LogLevel.info, message, context: context);
  }

  void warn(String message, {Map<String, dynamic>? context}) {
    _log(LogLevel.warn, message, context: context);
  }

  void error(String message,
      {Map<String, dynamic>? context, String? stackTrace}) {
    _log(LogLevel.error, message, context: context, stackTrace: stackTrace);
  }

  void fatal(String message,
      {Map<String, dynamic>? context, String? stackTrace}) {
    _log(LogLevel.fatal, message, context: context, stackTrace: stackTrace);
  }

  void _log(
    LogLevel level,
    String message, {
    Map<String, dynamic>? context,
    String? stackTrace,
  }) {
    if (level.level < _minLevel.level) return;

    final entry = LogEntry(
      timestamp: DateTime.now(),
      level: level,
      message: message,
      context: context,
      stackTrace: stackTrace,
    );

    for (final output in _outputs) {
      output.write(entry);
    }
  }

  Future<void> close() async {
    for (final output in _outputs) {
      await output.close();
    }
  }
}
