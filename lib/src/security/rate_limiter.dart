import 'dart:async';

import '../core/middleware.dart';
import '../core/context.dart';
import '../cache/cache.dart';

class RateLimiter {
  final CacheManager? cache;
  final int maxRequests;
  final Duration window;
  final String keyGenerator;

  RateLimiter({
    this.cache,
    this.maxRequests = 100,
    this.window = const Duration(minutes: 1),
    this.keyGenerator = 'ip',
  });

  Middleware middleware() {
    return (Context context, NextFunction next) async {
      if (cache == null) {
        // No cache available, skip rate limiting
        return await next();
      }

      final key = _generateKey(context);
      final current = await _getCurrentCount(key);

      if (current >= maxRequests) {
        final resetTime = await _getResetTime(key);

        context.response.headers({
          'x-ratelimit-limit': maxRequests.toString(),
          'x-ratelimit-remaining': '0',
          'x-ratelimit-reset': resetTime.toString(),
        });

        context.response.status(429).json({
          'error': 'Too Many Requests',
          'message': 'Rate limit exceeded. Try again later.',
          'reset_at': DateTime.fromMillisecondsSinceEpoch(resetTime * 1000)
              .toIso8601String(),
        });
        return;
      }

      // Increment counter
      await _incrementCounter(key);

      // Add rate limit headers
      context.response.headers({
        'x-ratelimit-limit': maxRequests.toString(),
        'x-ratelimit-remaining': (maxRequests - current - 1).toString(),
      });

      await next();
    };
  }

  String _generateKey(Context context) {
    switch (keyGenerator) {
      case 'ip':
        return 'rate_limit:${context.request.remoteAddress}';
      case 'user':
        final user = context.local('user');
        return user != null
            ? 'rate_limit:user:${user}'
            : 'rate_limit:${context.request.remoteAddress}';
      default:
        return 'rate_limit:${context.request.remoteAddress}';
    }
  }

  Future<int> _getCurrentCount(String key) async {
    return await cache!.get<int>(key) ?? 0;
  }

  Future<void> _incrementCounter(String key) async {
    final current = await _getCurrentCount(key);
    await cache!.set(key, current + 1, duration: window);
  }

  Future<int> _getResetTime(String key) async {
    // This is a simplified implementation
    // In a real implementation, you'd store the window start time
    return (DateTime.now().millisecondsSinceEpoch ~/ 1000) + window.inSeconds;
  }
}
