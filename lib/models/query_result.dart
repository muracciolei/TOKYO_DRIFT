enum SqlQueryType { select, insert, update, delete, create, drop, alter, other }

class QueryResult {
  final bool isSuccess;
  final List<Map<String, dynamic>>? data;
  final String? error;
  final DateTime timestamp;
  final SqlQueryType queryType;
  final int? affectedRows;

  QueryResult({
    required this.isSuccess,
    this.data,
    this.error,
    required this.timestamp,
    this.queryType = SqlQueryType.other,
    this.affectedRows,
  });
}
