import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// SQLite database stored in the application's private Android storage.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _database;
  Future<Database>? _opening;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _opening ??= _open();
    _database = await _opening;
    _opening = null;
    return _database!;
  }

  Future<Database> _open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      path.join(directory, 'phone_spares.db'),
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE brands (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL COLLATE NOCASE UNIQUE,
          created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
        )''');
        await db.execute('''CREATE TABLE phones (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          brand_id INTEGER NOT NULL,
          model TEXT NOT NULL COLLATE NOCASE,
          model_code TEXT,
          notes TEXT,
          created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE RESTRICT,
          UNIQUE (brand_id, model, model_code)
        )''');
        await db.execute('''CREATE TABLE part_categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL COLLATE NOCASE UNIQUE,
          created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
        )''');
        await db.execute('''CREATE TABLE parts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category_id INTEGER NOT NULL,
          part_name TEXT NOT NULL,
          part_code TEXT,
          description TEXT,
          FOREIGN KEY (category_id) REFERENCES part_categories(id) ON DELETE RESTRICT
        )''');
        await db.execute('''CREATE TABLE compatibilities (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          base_phone_id INTEGER NOT NULL,
          compatible_phone_id INTEGER NOT NULL,
          category_id INTEGER NOT NULL,
          part_id INTEGER,
          compatibility_level TEXT NOT NULL DEFAULT 'مؤكد',
          notes TEXT,
          created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY (base_phone_id) REFERENCES phones(id) ON DELETE CASCADE,
          FOREIGN KEY (compatible_phone_id) REFERENCES phones(id) ON DELETE CASCADE,
          FOREIGN KEY (category_id) REFERENCES part_categories(id) ON DELETE RESTRICT,
          FOREIGN KEY (part_id) REFERENCES parts(id) ON DELETE SET NULL,
          CHECK (base_phone_id <> compatible_phone_id),
          UNIQUE (base_phone_id, compatible_phone_id, category_id, part_id)
        )''');
        await db.execute('CREATE INDEX idx_phones_model ON phones(model)');
        await db.execute('CREATE INDEX idx_compat_base ON compatibilities(base_phone_id)');
        await db.execute('CREATE INDEX idx_compat_other ON compatibilities(compatible_phone_id)');

        for (final name in ['Samsung', 'Apple', 'Xiaomi', 'Infinix', 'Tecno']) {
          await db.insert('brands', {'name': name});
        }
        for (final name in ['شاشة', 'بطارية', 'سوكت شحن', 'كاميرا']) {
          await db.insert('part_categories', {'name': name});
        }
      },
    );
  }

  Future<List<Map<String, Object?>>> query(
    String sql, [List<Object?> arguments = const []]
  ) async => (await database).rawQuery(sql, arguments);

  Future<int> insert(String table, Map<String, Object?> values) async =>
      (await database).insert(table, values);

  Future<int> update(String table, Map<String, Object?> values, int id) async =>
      (await database).update(table, values, where: 'id = ?', whereArgs: [id]);

  Future<int> delete(String table, int id) async =>
      (await database).delete(table, where: 'id = ?', whereArgs: [id]);

  Future<int> count(String table) async {
    final result = await query('SELECT COUNT(*) AS total FROM $table');
    return (result.first['total'] as int?) ?? 0;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
    _opening = null;
  }
}
