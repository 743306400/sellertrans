import 'dart:io';

import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../log/log_manager.dart';

class DatabaseService extends GetxService {
  static DatabaseService get to => Get.find();
  late Database _db;

  Database get db => _db;
  bool _initialized = false;

  @override
  void onInit() {
    init();
    super.onInit();
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      sqfliteFfiInit();
      final dbPath = await _getDbPath();
      _db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
      LogManager.info('Database initialized at $dbPath');
    } catch (e, stack) {
      LogManager.error('Database init failed', e, stack);
      rethrow;
    }
  }

  Future<String> _getDbPath() async {
    final dir = await getApplicationSupportDirectory();
    final dbDir = p.join(dir.path, 'sellertrans');
    await Directory(dbDir).create(recursive: true);
    return p.join(dbDir, 'sellertrans.db');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE terms (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        source_text  TEXT NOT NULL,
        target_text  TEXT NOT NULL,
        source_lang  TEXT NOT NULL DEFAULT 'zh',
        target_lang  TEXT NOT NULL DEFAULT 'en',
        category     TEXT,
        source       TEXT NOT NULL DEFAULT 'user',
        is_enabled   INTEGER NOT NULL DEFAULT 1,
        platforms    TEXT,
        notes        TEXT,
        created_at   TEXT NOT NULL,
        updated_at   TEXT NOT NULL
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_terms_source ON terms(source_lang, target_lang, source_text)');
    await db.execute('CREATE INDEX idx_terms_category ON terms(category)');

    await db.execute('''
      CREATE TABLE translation_history (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        source_text     TEXT NOT NULL,
        translated_text TEXT NOT NULL,
        source_lang     TEXT NOT NULL,
        target_lang     TEXT NOT NULL,
        matched_terms   TEXT,
        type            TEXT NOT NULL DEFAULT 'translate',
        created_at      TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TRIGGER cleanup_history AFTER INSERT ON translation_history
      BEGIN
          DELETE FROM translation_history WHERE id NOT IN (
              SELECT id FROM translation_history ORDER BY created_at DESC LIMIT 50
          );
      END
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // 默认设置
    await db.execute(
      "INSERT OR IGNORE INTO settings (key, value) VALUES ('theme', 'light')");
    await db.execute(
      "INSERT OR IGNORE INTO settings (key, value) VALUES ('auto_launch', 'false')");
    await db.execute(
      "INSERT OR IGNORE INTO settings (key, value) VALUES ('always_on_top', 'false')");

    LogManager.info('Database tables created');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "INSERT OR IGNORE INTO settings (key, value) VALUES ('always_on_top', 'false')");
    }
  }

  /// 批量插入内置术语（首次启动或重置）
  Future<void> importBuiltinTerms(List<Map<String, dynamic>> terms) async {
    final now = DateTime.now().toIso8601String();
    final batch = _db.batch();
    for (final t in terms) {
      batch.rawInsert(
        'INSERT OR IGNORE INTO terms '
        '(source_text, target_text, source_lang, target_lang, category, source, is_enabled, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          t['source_text'], t['target_text'], 'zh', 'en',
          t['category'], 'builtin', 1, now, now,
        ],
      );
    }
    await batch.commit(noResult: true);
    LogManager.info('Builtin terms imported: ${terms.length}');
  }

  /// 检查内置术语是否已导入
  Future<bool> hasBuiltinTerms() async {
    final result = await _db.rawQuery(
      "SELECT COUNT(*) as cnt FROM terms WHERE source = 'builtin'",
    );
    return (result.first['cnt'] as int) > 0;
  }
}
