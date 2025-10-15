import 'dart:async';

abstract class CacheManager {
  Future<T?> get<T>(String key);
  Future<void> set<T>(String key, T value, {Duration? duration});
  Future<void> delete(String key);
  Future<void> clear();
  Future<bool> exists(String key);
  Future<List<String>> keys([String? pattern]);
}

class MemoryCacheManager implements CacheManager {
  final Map<String, _CacheEntry> _cache = {};
  Timer? _cleanupTimer;

  MemoryCacheManager() {
    _startCleanup();
  }

  void _startCleanup() {
    _cleanupTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _cleanup();
    });
  }

  void _cleanup() {
    final now = DateTime.now();
    _cache.removeWhere((key, entry) => entry.isExpired(now));
  }

  @override
  Future<T?> get<T>(String key) async {
    final entry = _cache[key];
    if (entry == null || entry.isExpired(DateTime.now())) {
      _cache.remove(key);
      return null;
    }
    return entry.value as T?;
  }

  @override
  Future<void> set<T>(String key, T value, {Duration? duration}) async {
    final expiry = duration != null ? DateTime.now().add(duration) : null;
    _cache[key] = _CacheEntry(value, expiry);
  }

  @override
  Future<void> delete(String key) async {
    _cache.remove(key);
  }

  @override
  Future<void> clear() async {
    _cache.clear();
  }

  @override
  Future<bool> exists(String key) async {
    final entry = _cache[key];
    if (entry == null || entry.isExpired(DateTime.now())) {
      _cache.remove(key);
      return false;
    }
    return true;
  }

  @override
  Future<List<String>> keys([String? pattern]) async {
    final now = DateTime.now();
    final validKeys = _cache.entries
        .where((entry) => !entry.value.isExpired(now))
        .map((entry) => entry.key)
        .toList();

    if (pattern == null) return validKeys;

    final regex = RegExp(pattern.replaceAll('*', '.*'));
    return validKeys.where((key) => regex.hasMatch(key)).toList();
  }

  void dispose() {
    _cleanupTimer?.cancel();
    _cache.clear();
  }
}

class _CacheEntry {
  final dynamic value;
  final DateTime? expiry;

  _CacheEntry(this.value, this.expiry);

  bool isExpired(DateTime now) {
    return expiry != null && now.isAfter(expiry!);
  }
}

// Cache decorators and utilities
class CacheDecorator {
  final CacheManager _cache;

  CacheDecorator(this._cache);

  Future<T> remember<T>(
    String key,
    Future<T> Function() callback, {
    Duration? duration,
  }) async {
    final cached = await _cache.get<T>(key);
    if (cached != null) return cached;

    final value = await callback();
    await _cache.set(key, value, duration: duration);
    return value;
  }

  Future<T> rememberForever<T>(
    String key,
    Future<T> Function() callback,
  ) async {
    return remember(key, callback);
  }

  Future<void> forget(String key) async {
    await _cache.delete(key);
  }

  Future<void> flush() async {
    await _cache.clear();
  }
}
