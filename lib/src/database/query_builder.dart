import 'database.dart';

class QueryBuilder {
  final String _tableName;
  final DatabaseManager _db;
  final List<String> _select = [];
  final List<String> _where = [];
  final List<dynamic> _parameters = [];
  final List<String> _joins = [];
  final List<String> _orderBy = [];
  final List<String> _groupBy = [];
  String? _having;
  int? _limitValue;
  int? _offsetValue;

  QueryBuilder(this._tableName, this._db);

  QueryBuilder select(List<String> columns) {
    _select.addAll(columns);
    return this;
  }

  QueryBuilder where(String column, dynamic value, [String operator = '=']) {
    _where.add('$column $operator ?');
    _parameters.add(value);
    return this;
  }

  QueryBuilder whereIn(String column, List<dynamic> values) {
    final placeholders = values.map((_) => '?').join(', ');
    _where.add('$column IN ($placeholders)');
    _parameters.addAll(values);
    return this;
  }

  QueryBuilder whereNull(String column) {
    _where.add('$column IS NULL');
    return this;
  }

  QueryBuilder whereNotNull(String column) {
    _where.add('$column IS NOT NULL');
    return this;
  }

  QueryBuilder whereBetween(String column, dynamic start, dynamic end) {
    _where.add('$column BETWEEN ? AND ?');
    _parameters.addAll([start, end]);
    return this;
  }

  QueryBuilder whereLike(String column, String pattern) {
    _where.add('$column LIKE ?');
    _parameters.add(pattern);
    return this;
  }

  QueryBuilder whereRaw(String condition, [List<dynamic>? parameters]) {
    _where.add(condition);
    if (parameters != null) {
      _parameters.addAll(parameters);
    }
    return this;
  }

  QueryBuilder join(String table, String condition) {
    _joins.add('INNER JOIN $table ON $condition');
    return this;
  }

  QueryBuilder leftJoin(String table, String condition) {
    _joins.add('LEFT JOIN $table ON $condition');
    return this;
  }

  QueryBuilder rightJoin(String table, String condition) {
    _joins.add('RIGHT JOIN $table ON $condition');
    return this;
  }

  QueryBuilder orderBy(String column, [String direction = 'ASC']) {
    _orderBy.add('$column $direction');
    return this;
  }

  QueryBuilder groupBy(String column) {
    _groupBy.add(column);
    return this;
  }

  QueryBuilder having(String condition) {
    _having = condition;
    return this;
  }

  QueryBuilder limit(int count) {
    _limitValue = count;
    return this;
  }

  QueryBuilder offset(int count) {
    _offsetValue = count;
    return this;
  }

  Future<List<Map<String, dynamic>>> get() async {
    final sql = _buildSelectQuery();
    return await _db.query(sql, _parameters);
  }

  Future<Map<String, dynamic>?> first() async {
    limit(1);
    final results = await get();
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> count() async {
    final originalSelect = List<String>.from(_select);
    _select.clear();
    _select.add('COUNT(*) as count');
    
    final result = await first();
    
    _select.clear();
    _select.addAll(originalSelect);
    
    return result?['count'] ?? 0;
  }

  Future<bool> exists() async {
    final count = await this.count();
    return count > 0;
  }

  Future<int> insert(Map<String, dynamic> data) async {
    final columns = data.keys.join(', ');
    final placeholders = data.values.map((_) => '?').join(', ');
    final sql = 'INSERT INTO $_tableName ($columns) VALUES ($placeholders)';
    
    return await _db.execute(sql, data.values.toList());
  }

  Future<int> update(Map<String, dynamic> data) async {
    if (data.isEmpty) return 0;
    
    final setClause = data.keys.map((key) => '$key = ?').join(', ');
    final parameters = [...data.values, ..._parameters];
    
    String sql = 'UPDATE $_tableName SET $setClause';
    
    if (_where.isNotEmpty) {
      sql += ' WHERE ${_where.join(' AND ')}';
    }
    
    return await _db.execute(sql, parameters);
  }

  Future<int> delete() async {
    String sql = 'DELETE FROM $_tableName';
    
    if (_where.isNotEmpty) {
      sql += ' WHERE ${_where.join(' AND ')}';
    }
    
    return await _db.execute(sql, _parameters);
  }

  String _buildSelectQuery() {
    final selectClause = _select.isEmpty ? '*' : _select.join(', ');
    String sql = 'SELECT $selectClause FROM $_tableName';
    
    if (_joins.isNotEmpty) {
      sql += ' ${_joins.join(' ')}';
    }
    
    if (_where.isNotEmpty) {
      sql += ' WHERE ${_where.join(' AND ')}';
    }
    
    if (_groupBy.isNotEmpty) {
      sql += ' GROUP BY ${_groupBy.join(', ')}';
    }
    
    if (_having != null) {
      sql += ' HAVING $_having';
    }
    
    if (_orderBy.isNotEmpty) {
      sql += ' ORDER BY ${_orderBy.join(', ')}';
    }
    
    if (_limitValue != null) {
      sql += ' LIMIT $_limitValue';
    }
    
    if (_offsetValue != null) {
      sql += ' OFFSET $_offsetValue';
    }
    
    return sql;
  }

  // Helper methods for pagination
  Future<PaginationResult> paginate(int page, int perPage) async {
    final totalCount = await count();
    final totalPages = (totalCount / perPage).ceil();
    
    offset((page - 1) * perPage);
    limit(perPage);
    
    final data = await get();
    
    return PaginationResult(
      data: data,
      currentPage: page,
      perPage: perPage,
      totalCount: totalCount,
      totalPages: totalPages,
      hasNextPage: page < totalPages,
      hasPrevPage: page > 1,
    );
  }
}

class PaginationResult {
  final List<Map<String, dynamic>> data;
  final int currentPage;
  final int perPage;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPrevPage;

  PaginationResult({
    required this.data,
    required this.currentPage,
    required this.perPage,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPrevPage,
  });

  Map<String, dynamic> toJson() {
    return {
      'data': data,
      'pagination': {
        'current_page': currentPage,
        'per_page': perPage,
        'total_count': totalCount,
        'total_pages': totalPages,
        'has_next_page': hasNextPage,
        'has_prev_page': hasPrevPage,
      }
    };
  }
}