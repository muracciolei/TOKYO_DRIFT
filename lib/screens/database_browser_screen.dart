import 'package:flutter/material.dart';
import '../models/database_connection.dart';
import '../models/query_result.dart';
import '../widgets/database_tree_view.dart';
import '../widgets/table_structure_panel.dart';
import '../widgets/sql_editor_panel.dart';
import '../widgets/data_browser_panel.dart';

class DatabaseBrowserScreen extends StatefulWidget {
  final DatabaseConnection? database;
  final VoidCallback onDatabaseClosed;
  final Future<void> Function()? onSchemaChanged;

  const DatabaseBrowserScreen({
    super.key,
    this.database,
    required this.onDatabaseClosed,
    this.onSchemaChanged,
  });

  @override
  State<DatabaseBrowserScreen> createState() => _DatabaseBrowserScreenState();
}

class _DatabaseBrowserScreenState extends State<DatabaseBrowserScreen> {
  String? _selectedTable;
  final List<QueryResult> _queryHistory = [];
  
  // Ratios for adjustable layout
  double _topRowHeightRatio = 0.6; // 60% top, 40% bottom
  double _sqlEditorWidthRatio = 1 / 3;
  double _resultsWidthRatio = 1 / 3;
  double _databaseStructureWidthRatio = 1 / 3;

  @override
  void didUpdateWidget(covariant DatabaseBrowserScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.database != null &&
        _selectedTable != null &&
        !widget.database!.tables.contains(_selectedTable)) {
      setState(() {
        _selectedTable = null;
      });
    }
  }

  void _onTableSelected(String tableName) {
    if (tableName == '__sql_mode__') {
      // Keep the current selected table when entering SQL mode
      return;
    }

    setState(() {
      _selectedTable = tableName;
    });
  }

  void _onQueryExecuted(QueryResult result) {
    final queryType = result.queryType;
    final isSchemaChange = queryType == SqlQueryType.create || 
                           queryType == SqlQueryType.drop || 
                           queryType == SqlQueryType.alter;
    
    setState(() {
      _queryHistory.add(result);
      
      // Keep only last 50 executions
      if (_queryHistory.length > 50) {
        _queryHistory.removeLast();
      }
    });
    
    // Auto-refresh Browse Data panel if a table is selected
    if (_selectedTable != null && queryType != SqlQueryType.select) {
      setState(() {
        // Trigger rebuild
      });
    }
    
    // If schema changed, refresh the database tree (tables and views)
    if (isSchemaChange) {
      widget.onSchemaChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Left panel - Database tree view
          Container(
            width: 300,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(
                  color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                ),
              ),
            ),
            child: DatabaseTreeView(
              database: widget.database,
              onTableSelected: _onTableSelected,
              onDatabaseClosed: widget.onDatabaseClosed,
              selectedTable: _selectedTable,
            ),
          ),
          // Right panel - Main content area
          Expanded(
            child: widget.database != null ? _buildMainLayout() : _buildWelcomeScreen(),
          ),
        ],
      ),
    );
  }

  Widget _buildMainLayout() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalHeight = constraints.maxHeight;
        final totalWidth = constraints.maxWidth;
        
        // Calculate heights
        final topRowHeight = (totalHeight * _topRowHeightRatio).clamp(150.0, totalHeight - 150.0);
        final bottomRowHeight = totalHeight - topRowHeight - 8; // 8px for drag handle
        
        // Calculate widths (accounting for 2 drag handles of 8px each)
        final availableWidth = totalWidth - 16;
        final sqlEditorWidth = (availableWidth * _sqlEditorWidthRatio).clamp(200.0, availableWidth - 400);
        final resultsWidth = (availableWidth * _resultsWidthRatio).clamp(200.0, availableWidth - 400);
        final databaseStructureWidth = availableWidth - sqlEditorWidth - resultsWidth;
        
        return Column(
          children: [
            // Top row with 3 panels: SQL Editor, Results, Database Structure
            SizedBox(
              height: topRowHeight,
              child: Row(
                children: [
                  // SQL Editor
                  SizedBox(
                    width: sqlEditorWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          right: BorderSide(
                            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                          ),
                          bottom: BorderSide(
                            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildSectionHeader('Execute SQL', Icons.code),
                          Expanded(
                            child: SqlEditorPanel(
                              databasePath: widget.database!.path,
                              onSchemaChanged: widget.onSchemaChanged,
                              onQueryExecuted: _onQueryExecuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Vertical drag handle between SQL Editor and Results
                  _buildVerticalDragHandle(
                    onDrag: (dx) {
                      setState(() {
                        final deltaRatio = dx / availableWidth;
                        _sqlEditorWidthRatio = (_sqlEditorWidthRatio + deltaRatio).clamp(0.2, 0.6);
                        _resultsWidthRatio = (_resultsWidthRatio - deltaRatio).clamp(0.2, 0.6);
                        _databaseStructureWidthRatio = 1 - _sqlEditorWidthRatio - _resultsWidthRatio;
                      });
                    },
                  ),
                  // Results
                  SizedBox(
                    width: resultsWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          right: BorderSide(
                            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                          ),
                          bottom: BorderSide(
                            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildSectionHeader('Results', Icons.table_rows),
                          Expanded(
                            child: _buildResultsPanel(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Vertical drag handle between Results and Database Structure
                  _buildVerticalDragHandle(
                    onDrag: (dx) {
                      setState(() {
                        final deltaRatio = dx / availableWidth;
                        _resultsWidthRatio = (_resultsWidthRatio + deltaRatio).clamp(0.2, 0.6);
                        _databaseStructureWidthRatio = (_databaseStructureWidthRatio - deltaRatio).clamp(0.2, 0.6);
                        _sqlEditorWidthRatio = 1 - _resultsWidthRatio - _databaseStructureWidthRatio;
                      });
                    },
                  ),
                  // Database Structure
                  SizedBox(
                    width: databaseStructureWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildSectionHeader('Database Structure', Icons.account_tree),
                          Expanded(
                            child: _selectedTable == null
                                ? _buildChooseTableMessage('CHOOSE A TABLE OR VIEW')
                                : _buildDatabaseStructureContent(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Horizontal drag handle between top row and bottom row
            _buildHorizontalDragHandle(
              onDrag: (dy) {
                setState(() {
                  final newHeight = topRowHeight + dy;
                  _topRowHeightRatio = (newHeight / totalHeight).clamp(0.2, 0.8);
                });
              },
            ),
            // Bottom row with Browse Data (wide view)
            SizedBox(
              height: bottomRowHeight,
              child: Column(
                children: [
                  _buildSectionHeader('Browse Data', Icons.table_view),
                  Expanded(
                    child: _selectedTable == null
                        ? _buildChooseTableMessage('CHOOSE A TABLE OR VIEW')
                        : _buildBrowseDataContent(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildVerticalDragHandle({required ValueChanged<double> onDrag}) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeLeftRight,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
        child: Container(
          width: 8,
          color: Colors.transparent,
          child: Center(
            child: Container(
              width: 2,
              height: 32,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalDragHandle({required ValueChanged<double> onDrag}) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeUpDown,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragUpdate: (details) => onDrag(details.delta.dy),
        child: Container(
          height: 8,
          color: Colors.transparent,
          child: Center(
            child: Container(
              height: 2,
              width: 32,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );
  }  Widget _buildSectionHeader(String title, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChooseTableMessage(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.table_chart_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select a table from the tree on the left',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDatabaseStructureContent() {
    // Check if table or view exists
    final isTable = widget.database!.tables.contains(_selectedTable);
    
    // For Drift files, also check if it's a view
    bool isView = false;
    if (widget.database!.type == DatabaseType.driftSchema) {
      final schema = widget.database!.driftSchema;
      if (schema != null) {
        isView = schema.views.any((v) => v.name == _selectedTable);
      }
    }
    
    if (!isTable && !isView) {
      return _buildNoStructureMessage();
    }

    return TableStructurePanel(
      database: widget.database!,
      tableName: _selectedTable!,
    );
  }

  Widget _buildBrowseDataContent() {
    // Check if table or view exists
    final isTable = widget.database!.tables.contains(_selectedTable);
    
    // For Drift files, also check if it's a view
    bool isView = false;
    if (widget.database!.type == DatabaseType.driftSchema) {
      // Check if it's a view by querying the schema
      final schema = widget.database!.driftSchema;
      if (schema != null) {
        isView = schema.views.any((v) => v.name == _selectedTable);
      }
    }
    
    if (!isTable && !isView) {
      return _buildNoStructureMessage();
    }

    return DataBrowserPanel(
      database: widget.database!,
      tableName: _selectedTable!,
    );
  }

  Widget _buildNoStructureMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.warning_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.error.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'TABLE WITHOUT STRUCTURE OR DATA',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.error.withOpacity(0.7),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This table appears to be empty or malformed',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsPanel() {
    if (_queryHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.table_chart,
              size: 48,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No queries executed yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Execute queries in SQL Editor to see results here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Show query results with latest first
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _queryHistory.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        // Show latest first
        final result = _queryHistory[_queryHistory.length - 1 - index];
        return _buildQueryResultCard(result, Theme.of(context));
      },
    );
  }

  Widget _buildQueryResultCard(QueryResult result, ThemeData theme) {
    final success = result.isSuccess;
    final hasData = result.data?.isNotEmpty == true;

    return Card(
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with status
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: success
                  ? theme.colorScheme.primaryContainer.withOpacity(0.3)
                  : theme.colorScheme.errorContainer.withOpacity(0.3),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  success ? Icons.check_circle : Icons.error,
                  color: success
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  success ? 'Executed successfully' : 'Query error',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: success
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onErrorContainer,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatTimestamp(result.timestamp),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: success
                        ? theme.colorScheme.onPrimaryContainer.withOpacity(0.7)
                        : theme.colorScheme.onErrorContainer.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          // Body with results/error
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!success && result.error != null) ...[
                  // Show error message
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.colorScheme.error.withOpacity(0.2),
                      ),
                    ),
                    child: Text(
                      result.error!,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ] else if (hasData) ...[
                  // Show data table for SELECT queries
                  _buildDataTable(result.data!, theme),
                ] else if (result.affectedRows != null) ...[
                  // Show affected rows for DML queries
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Affected rows: ${result.affectedRows}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ] else ...[
                  // Generic success message
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _getSuccessMessage(result.queryType),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataTable(List<Map<String, dynamic>> data, ThemeData theme) {
    if (data.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Text(
          'The query returned no results',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      );
    }

    final columns = data.first.keys.toList();

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 48,
          dataRowMinHeight: 40,
          dataRowMaxHeight: 60,
          columnSpacing: 24,
          headingTextStyle: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
          dataTextStyle: theme.textTheme.bodySmall?.copyWith(
            fontFamily: 'monospace',
            color: theme.colorScheme.onSurface.withOpacity(0.8),
          ),
          columns: columns.map((column) {
            return DataColumn(
              label: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(column),
              ),
            );
          }).toList(),
          rows: data.map((row) {
            return DataRow(
              cells: columns.map((column) {
                final value = row[column];
                return DataCell(
                  Container(
                    constraints: const BoxConstraints(maxWidth: 200),
                    child: Text(
                      value?.toString() ?? 'NULL',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: value == null
                            ? theme.colorScheme.onSurface.withOpacity(0.5)
                            : null,
                        fontStyle: value == null ? FontStyle.italic : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _getSuccessMessage(SqlQueryType queryType) {
    switch (queryType) {
      case SqlQueryType.create:
        return 'CREATE executed successfully. Schema updated.';
      case SqlQueryType.drop:
        return 'DROP executed successfully. Schema updated.';
      case SqlQueryType.alter:
        return 'ALTER executed successfully. Schema updated.';
      case SqlQueryType.insert:
        return 'INSERT executed successfully.';
      case SqlQueryType.update:
        return 'UPDATE executed successfully.';
      case SqlQueryType.delete:
        return 'DELETE executed successfully.';
      default:
        return 'Query executed successfully.';
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 1) {
      return 'Now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  Widget _buildWelcomeScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.storage,
            size: 96,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
          ),
          const SizedBox(height: 24),
          Text(
            'TOKYO DRIFT',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'Open a database to start browsing',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}
