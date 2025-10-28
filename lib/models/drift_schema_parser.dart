import 'dart:io';

class DriftSchemaParser {
  static Future<DriftSchemaInfo> parseFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Drift file does not exist: $filePath');
    }

    final content = await file.readAsString();
    return _parseContent(content, filePath);
  }

  static DriftSchemaInfo _parseContent(String content, String filePath) {
    final tables = <DriftTableInfo>[];
    final views = <DriftViewInfo>[];

    // Parsear tablas
    final tableRegex = RegExp(
      r'class\s+(\w+)\s+extends\s+Table\s*\{([^}]+)\}',
      multiLine: true,
      dotAll: true,
    );
    
    for (final match in tableRegex.allMatches(content)) {
      final tableName = match.group(1)!;
      final tableBody = match.group(2)!;
      final columns = <DriftColumnInfo>[];
      
      final columnLines = tableBody.split('\n');
      for (final line in columnLines) {
        final trimmed = line.trim();
        if (trimmed.contains('=>')) {
          final columnInfo = _parseColumnDefinition(trimmed);
          if (columnInfo != null) {
            columns.add(columnInfo);
          }
        }
      }
      
      if (columns.isNotEmpty) {
        tables.add(DriftTableInfo(name: tableName, columns: columns));
      }
    }

    // Parsear vistas - usar comillas simples y capturar todo hasta la comilla de cierre
    final viewRegex = RegExp(
      r"class\s+(\w+)\s+extends\s+View\s*\{[^}]*createViewStmt\s*=>\s*'(.+?)'",
      multiLine: true,
      dotAll: true,
    );
    
    for (final match in viewRegex.allMatches(content)) {
      final viewClassName = match.group(1)!;
      final viewStmt = match.group(2)!;
      
      views.add(
        DriftViewInfo(
          name: _viewClassNameToViewName(viewClassName),
          createViewStmt: viewStmt,
        ),
      );
    }

    // Extraer nombre de la base de datos de la anotación @DriftDatabase
    String? databaseName;
    final dbMatch = RegExp(r'@DriftDatabase\s*\([^)]*\)').firstMatch(content);
    if (dbMatch != null) {
      final classMatch = RegExp(
        r'class\s+(\w+)\s+extends',
      ).firstMatch(content.substring(dbMatch.end));
      if (classMatch != null) {
        databaseName = classMatch.group(1);
      }
    }

    return DriftSchemaInfo(
      filePath: filePath,
      databaseName: databaseName ?? 'UnknownDatabase',
      tables: tables,
      views: views,
    );
  }
  
  static String _viewClassNameToViewName(String className) {
    // Convertir de PascalCase a snake_case
    return className
        .replaceAllMapped(
          RegExp(r'[A-Z]'),
          (match) => '_${match.group(0)!.toLowerCase()}',
        )
        .substring(1); // Remove leading underscore
  }

  static DriftColumnInfo? _parseColumnDefinition(String line) {
    // Ejemplos de líneas a parsear:
    // IntColumn get id => integer().autoIncrement()();
    // TextColumn get nombre => text()();
    // RealColumn get peso => real()();
    // DateTimeColumn get fecha => dateTime().withDefault(currentDateAndTime)();

    final getMatch = RegExp(
      r'(\w+)\s+get\s+(\w+)\s*=>\s*(.+)',
    ).firstMatch(line);
    if (getMatch == null) return null;

    final columnType = getMatch.group(1)!;
    final columnName = getMatch.group(2)!;
    final definition = getMatch.group(3)!;

    // Determinar tipo SQL equivalente
    String sqlType;
    switch (columnType) {
      case 'IntColumn':
        sqlType = 'INTEGER';
        break;
      case 'TextColumn':
        sqlType = 'TEXT';
        break;
      case 'RealColumn':
        sqlType = 'REAL';
        break;
      case 'DateTimeColumn':
        sqlType = 'INTEGER'; // Drift almacena DateTime como Unix timestamp
        break;
      case 'BoolColumn':
        sqlType = 'INTEGER'; // Drift almacena bool como 0/1
        break;
      default:
        sqlType = 'TEXT';
    }

    // Detectar constraints
    final isPrimaryKey = definition.contains('autoIncrement()');
    final isNotNull = !definition.contains('nullable()');
    final hasDefault =
        definition.contains('withDefault(') ||
        definition.contains('clientDefault(');

    return DriftColumnInfo(
      name: columnName,
      dartType: columnType,
      sqlType: sqlType,
      isPrimaryKey: isPrimaryKey,
      isNotNull: isNotNull,
      hasDefault: hasDefault,
    );
  }
}

class DriftSchemaInfo {
  final String filePath;
  final String databaseName;
  final List<DriftTableInfo> tables;
  final List<DriftViewInfo> views;

  DriftSchemaInfo({
    required this.filePath,
    required this.databaseName,
    required this.tables,
    this.views = const [],
  });

  String get fileName => filePath.split(Platform.pathSeparator).last;

  int get size => File(filePath).lengthSync();

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

class DriftTableInfo {
  final String name;
  final List<DriftColumnInfo> columns;

  DriftTableInfo({required this.name, required this.columns});

  String get sqlTableName => _camelCaseToSnakeCase(name);

  static String _camelCaseToSnakeCase(String input) {
    return input
        .replaceAllMapped(
          RegExp(r'[A-Z]'),
          (match) => '_${match.group(0)!.toLowerCase()}',
        )
        .substring(1); // Remove leading underscore
  }
}

class DriftViewInfo {
  final String name;
  final String createViewStmt;

  DriftViewInfo({
    required this.name,
    required this.createViewStmt,
  });
}

class DriftColumnInfo {
  final String name;
  final String dartType;
  final String sqlType;
  final bool isPrimaryKey;
  final bool isNotNull;
  final bool hasDefault;

  DriftColumnInfo({
    required this.name,
    required this.dartType,
    required this.sqlType,
    required this.isPrimaryKey,
    required this.isNotNull,
    required this.hasDefault,
  });
}
