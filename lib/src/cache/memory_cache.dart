import 'dart:async';
import 'cache.dart';

class MemoryCacheEntry<T> {
  final T value;
  final DateTime expiresAt;

  MemoryCacheEntry(this.value, this.expiresAt);

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class MemoryCache implements CacheManager {
  final Map<String, MemoryCacheEntry> _cache = {};
  Timer? _cleanupTimer;

  MemoryCache({Duration cleanupInterval = const Duration(minutes: 5)}) {
    _cleanupTimer = Timer.periodic(cleanupInterval, (_) => _cleanup());
  }

  @override
  Future<T?> get<T>(String key) async {
    final entry = _cache[key];
    
    if (entry == null) return null;
    
    if (entry.isExpired) {
      _cache.remove(key);
      return null;
    }
    
    return entry.value as T?;
  }

  @override
  Future<void> set<T>(String key, T value, {Duration? duration}) async {
    final expiresAt = duration != null 
        ? DateTime.now().add(duration)
        : DateTime.now().add(const Duration(hours: 1)); // Default 1 hour
    
    _cache[key] = MemoryCacheEntry(value, expiresAt);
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
    if (entry == null) return false;
    
    if (entry.isExpired) {
      _cache.remove(key);
      return false;
    }
    
    return true;
  }

  @override
  Future<List<String>> keys([String? pattern]) async {
    final allKeys = _cache.keys.where((key) {
      final entry = _cache[key];
      return entry != null && !entry.isExpired;
    });

    if (pattern == null) return allKeys.toList();
    
    final regex = RegExp(pattern.replaceAll('*', '.*'));
    return allKeys.where((key) => regex.hasMatch(key)).toList();
  }

  void _cleanup() {
    final now = DateTime.now();
    _cache.removeWhere((key, entry) => now.isAfter(entry.expiresAt));
  }

  void dispose() {
    _cleanupTimer?.cancel();
    _cache.clear();
  }

  int get size => _cache.length;
  
  Map<String, dynamic> get stats => {
    'size': size,
    'expired_entries': _cache.values.where((entry) => entry.isExpired).length,
  };
}