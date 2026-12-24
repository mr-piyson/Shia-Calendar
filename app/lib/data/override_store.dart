import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

class OverrideStore {
  OverrideStore(this.database);

  final Database database;

  static Future<OverrideStore> open() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/announced_overrides.db');
    final database = sqlite3.open(file.path);
    database.execute('''
      CREATE TABLE IF NOT EXISTS overrides (
        id INTEGER PRIMARY KEY CHECK(id = 1),
        version INTEGER NOT NULL,
        json TEXT NOT NULL,
        issued TEXT
      )
    ''');
    return OverrideStore(database);
  }

  int get version {
    final row = database.select(
      'SELECT version FROM overrides WHERE id = 1',
    ).firstOrNull;
    return row == null ? 0 : row['version'] as int;
  }

  String? get json {
    final row = database.select(
      'SELECT json FROM overrides WHERE id = 1',
    ).firstOrNull;
    return row == null ? null : row['json'] as String;
  }

  void save({
    required int version,
    required String json,
    required String? issued,
  }) {
    database.execute(
      'INSERT OR REPLACE INTO overrides(id, version, json, issued) '
      'VALUES (1, ?, ?, ?)',
      [version, json, issued],
    );
  }

  void close() => database.close();
}
