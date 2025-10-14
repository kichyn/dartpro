import 'dart:convert';
import 'dart:math';
import '../core/application.dart';
import '../core/context.dart';
import '../core/request.dart';
import '../core/response.dart';
import '../database/database.dart';
import '../database/query_builder.dart';
import '../cache/cache.dart';

class TestDatabase implements DatabaseManager {
  final Map<String, List<Map<String, dynamic>>> _tables = {};

  @override
  Future<void> connect() async {
    // Mock connection - do nothing
  }

  @override
  Future<void> close() async {
    // Mock close - do nothing
  }

  @override
  Future<List<Map<String, dynamic>>> query(String sql, [List<dynamic>? parameters]) async {
    // Simple mock implementation
    return [];
  }

  @override
  Future<Map<String, dynamic>?> queryOne(String sql, [List<dynamic>? parameters]) async {
    final results = await query(sql, parameters);
    return results.isNotEmpty ? results.first : null;
  }

  @override
  Future<int> execute(String sql, [List<dynamic>? parameters]) async {
    // Mock execute - return 0 affected rows
    return 0;
  }

  @override
  Future<T> transaction<T>(Future<T> Function(DatabaseManager) action) async {
    return await action(this);
  }

  @override
  QueryBuilder table(String tableName) {
    return MockQueryBuilder(this, tableName);
  }

  void seed(String tableName, List<Map<String, dynamic>> data) {
    _tables[tableName] = List.from(data);
  }

  void clear([String? tableName]) {
    if (tableName != null) {
      _tables[tableName]?.clear();
    } else {
      _tables.clear();
    }
  }

  List<Map<String, dynamic>>? getTable(String tableName) {
    return _tables[tableName];
  }
}

class MockQueryBuilder implements QueryBuilder {
  final TestDatabase db;
  final String tableName;
  final List<Map<String, dynamic>> _wheres = [];
  final List<String> _selectColumns = [];
  String? _orderBy;
  String? _orderDirection;
  int? _limitValue;
  int? _offsetValue;

  MockQueryBuilder(this.db, this.tableName);

  @override
  QueryBuilder where(String column, dynamic value, [String operator = '=']) {
    _wheres.add({'column': column, 'value': value, 'operator': operator});
    return this;
  }

  @override
  QueryBuilder orderBy(String column, [String direction = 'ASC']) {
    _orderBy = column;
    _orderDirection = direction;
    return this;
  }

  @override
  QueryBuilder limit(int count) {
    _limitValue = count;
    return this;
  }

  @override
  QueryBuilder offset(int count) {
    _offsetValue = count;
    return this;
  }

  @override
  QueryBuilder select(List<String> columns) {
    _selectColumns.addAll(columns);
    return this;
  }

  @override
  QueryBuilder whereIn(String column, List<dynamic> values) {
    _wheres.add({'column': column, 'values': values, 'operator': 'in'});
    return this;
  }

  @override
  QueryBuilder whereNull(String column) {
    _wheres.add({'column': column, 'operator': 'null'});
    return this;
  }

  @override
  QueryBuilder whereNotNull(String column) {
    _wheres.add({'column': column, 'operator': 'not_null'});
    return this;
  }

  @override
  QueryBuilder whereBetween(String column, dynamic start, dynamic end) {
    _wheres.add({'column': column, 'start': start, 'end': end, 'operator': 'between'});
    return this;
  }

  @override
  QueryBuilder whereLike(String column, String pattern) {
    _wheres.add({'column': column, 'pattern': pattern, 'operator': 'like'});
    return this;
  }

  @override
  QueryBuilder whereRaw(String condition, [List<dynamic>? parameters]) {
    _wheres.add({'condition': condition, 'parameters': parameters, 'operator': 'raw'});
    return this;
  }

  @override
  QueryBuilder join(String table, String condition) {
    // Mock implementation - do nothing
    return this;
  }

  @override
  QueryBuilder leftJoin(String table, String condition) {
    // Mock implementation - do nothing
    return this;
  }

  @override
  QueryBuilder rightJoin(String table, String condition) {
    // Mock implementation - do nothing
    return this;
  }

  @override
  QueryBuilder groupBy(String column) {
    // Mock implementation - do nothing
    return this;
  }

  @override
  QueryBuilder having(String condition) {
    // Mock implementation - do nothing
    return this;
  }

  @override
  Future<List<Map<String, dynamic>>> get() async {
    var results = db._tables[tableName] ?? [];

    // Apply where conditions
    for (final where in _wheres) {
      results = results.where((row) => _matchesWhereCondition(row, where)).toList();
    }

    // Apply ordering
    if (_orderBy != null) {
      results.sort((a, b) {
        final aVal = a[_orderBy];
        final bVal = b[_orderBy];
        final comparison = Comparable.compare(aVal, bVal);
        return _orderDirection == 'DESC' ? -comparison : comparison;
      });
    }

    // Apply offset
    if (_offsetValue != null) {
      results = results.skip(_offsetValue!).toList();
    }

    // Apply limit
    if (_limitValue != null) {
      results = results.take(_limitValue!).toList();
    }

    return results;
  }

  @override
  Future<Map<String, dynamic>?> first() async {
    final results = await get();
    return results.isNotEmpty ? results.first : null;
  }

  @override
  Future<int> count() async {
    final results = await get();
    return results.length;
  }

  @override
  Future<bool> exists() async {
    final count = await this.count();
    return count > 0;
  }

  @override
  Future<PaginationResult> paginate(int page, int perPage) async {
    final allResults = await get();
    final totalCount = allResults.length;
    final totalPages = (totalCount / perPage).ceil();

    final startIndex = (page - 1) * perPage;
    final endIndex = startIndex + perPage;
    final pageData = allResults.sublist(
      startIndex.clamp(0, totalCount),
      endIndex.clamp(0, totalCount)
    );

    return PaginationResult(
      data: pageData,
      currentPage: page,
      perPage: perPage,
      totalCount: totalCount,
      totalPages: totalPages,
      hasNextPage: page < totalPages,
      hasPrevPage: page > 1,
    );
  }

  @override
  Future<int> insert(Map<String, dynamic> data) async {
    final table = db._tables[tableName] ??= [];
    final newData = Map<String, dynamic>.from(data);
    newData['id'] ??= _generateId();
    table.add(newData);
    return 1; // Return affected rows
  }

  @override
  Future<int> update(Map<String, dynamic> data) async {
    final table = db._tables[tableName] ?? [];
    int affectedRows = 0;
    for (int i = 0; i < table.length; i++) {
      if (_matchesWhereConditions(table[i])) {
        table[i] = {...table[i], ...data};
        affectedRows++;
      }
    }
    return affectedRows;
  }

  @override
  Future<int> delete() async {
    final table = db._tables[tableName] ?? [];
    final originalLength = table.length;
    table.removeWhere(_matchesWhereConditions);
    return originalLength - table.length;
  }

  bool _matchesWhereCondition(Map<String, dynamic> row, Map<String, dynamic> where) {
    final operator = where['operator'];
    switch (operator) {
      case '=':
        return row[where['column']] == where['value'];
      case '!=':
        return row[where['column']] != where['value'];
      case '>':
        return (row[where['column']] as num) > (where['value'] as num);
      case '<':
        return (row[where['column']] as num) < (where['value'] as num);
      case 'in':
        return (where['values'] as List).contains(row[where['column']]);
      case 'null':
        return row[where['column']] == null;
      case 'not_null':
        return row[where['column']] != null;
      case 'between':
        final value = row[where['column']];
        return value >= where['start'] && value <= where['end'];
      case 'like':
        final value = row[where['column']].toString();
        final pattern = where['pattern'].toString().replaceAll('%', '.*');
        return RegExp(pattern).hasMatch(value);
      case 'raw':
        // For simplicity, assume raw conditions always match in tests
        return true;
      default:
        return false;
    }
  }

  bool _matchesWhereConditions(Map<String, dynamic> row) {
    for (final where in _wheres) {
      if (!_matchesWhereCondition(row, where)) {
        return false;
      }
    }
    return true;
  }

  String _generateId() {
    return Random().nextInt(1000000).toString();
  }
}

class TestCache implements CacheManager {
  final Map<String, dynamic> _cache = {};

  @override
  Future<T?> get<T>(String key) async {
    return _cache[key] as T?;
  }

  @override
  Future<void> set<T>(String key, T value, {Duration? duration}) async {
    _cache[key] = value;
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
    return _cache.containsKey(key);
  }

  @override
  Future<List<String>> keys([String? pattern]) async {
    return _cache.keys.toList();
  }
}

class TestUtils {
  static Map<String, dynamic> createUser({
    String? id,
    String? email,
    String? name,
    List<String>? roles,
  }) {
    return {
      'id': id ?? Random().nextInt(1000000).toString(),
      'email': email ?? 'test${Random().nextInt(1000)}@example.com',
      'name': name ?? 'Test User',
      'roles': roles ?? ['user'],
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static Map<String, dynamic> createPost({
    String? id,
    String? title,
    String? content,
    String? authorId,
    String? status,
  }) {
    return {
      'id': id ?? Random().nextInt(1000000).toString(),
      'title': title ?? 'Test Post ${Random().nextInt(1000)}',
      'content': content ?? 'This is test content',
      'author_id': authorId ?? '1',
      'status': status ?? 'draft',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static String generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(length, (_) => chars.codeUnitAt(random.nextInt(chars.length)))
    );
  }
}