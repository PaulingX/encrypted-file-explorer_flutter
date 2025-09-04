import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 数据库服务类，负责管理本地SQLite数据库
class DatabaseService {
  static Database? _database;
  static const String _dbName = 'encrypted_file_explorer.db';
  static const int _dbVersion = 1;

  /// 获取数据库实例
  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// 初始化数据库
  static Future<Database> _initDatabase() async {
    // 桌面平台使用FFI
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // 获取数据库路径
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final dbPath =
        join(documentsDirectory.path, 'encrypted_file_explorer', _dbName);

    // 确保目录存在
    final dbDirectory = Directory(dirname(dbPath));
    if (!await dbDirectory.exists()) {
      await dbDirectory.create(recursive: true);
    }

    // 打开数据库
    return await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// 创建数据库表
  static Future<void> _onCreate(Database db, int version) async {
    // 文件缓存表
    await db.execute('''
      CREATE TABLE file_cache (
        path TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        isDirectory INTEGER NOT NULL,
        size INTEGER,
        lastModified INTEGER,
        isEncrypted INTEGER NOT NULL DEFAULT 0,
        originalName TEXT,
        parentPath TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    // 缩略图缓存表
    await db.execute('''
      CREATE TABLE thumbnail_cache (
        file_path TEXT PRIMARY KEY,
        thumbnail_path TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        file_size INTEGER,
        file_modified INTEGER
      )
    ''');

    // 应用配置表
    await db.execute('''
      CREATE TABLE app_config (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // 操作日志表
    await db.execute('''
      CREATE TABLE operation_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp INTEGER NOT NULL,
        operation TEXT NOT NULL,
        sourcePath TEXT NOT NULL,
        targetPath TEXT,
        status TEXT NOT NULL,
        error TEXT,
        details TEXT
      )
    ''');

    // 密码缓存表（加密存储）
    await db.execute('''
      CREATE TABLE password_cache (
        path_hash TEXT PRIMARY KEY,
        encrypted_password TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        last_used INTEGER NOT NULL
      )
    ''');

    // 创建索引
    await db.execute(
        'CREATE INDEX idx_file_cache_parent ON file_cache(parentPath)');
    await db.execute(
        'CREATE INDEX idx_file_cache_modified ON file_cache(lastModified)');
    await db.execute(
        'CREATE INDEX idx_operation_logs_timestamp ON operation_logs(timestamp)');
    await db.execute(
        'CREATE INDEX idx_thumbnail_cache_created ON thumbnail_cache(created_at)');
  }

  /// 数据库升级
  static Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
    // 这里处理数据库版本升级逻辑
    // 当前版本为1，暂时不需要升级逻辑
  }

  /// 关闭数据库
  static Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// 清理数据库（删除过期数据）
  static Future<void> cleanup() async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final oneWeekAgo = now - (7 * 24 * 60 * 60 * 1000); // 一周前

    // 清理过期的文件缓存
    await db
        .delete('file_cache', where: 'created_at < ?', whereArgs: [oneWeekAgo]);

    // 清理过期的缩略图缓存
    await db.delete('thumbnail_cache',
        where: 'created_at < ?', whereArgs: [oneWeekAgo]);

    // 清理过期的密码缓存（超过30天）
    final thirtyDaysAgo = now - (30 * 24 * 60 * 60 * 1000);
    await db.delete('password_cache',
        where: 'last_used < ?', whereArgs: [thirtyDaysAgo]);
  }

  /// 获取数据库文件大小
  static Future<int> getDatabaseSize() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final dbPath =
        join(documentsDirectory.path, 'encrypted_file_explorer', _dbName);
    final file = File(dbPath);

    if (await file.exists()) {
      return await file.length();
    }
    return 0;
  }

  /// 压缩数据库
  static Future<void> vacuum() async {
    final db = await database;
    await db.execute('VACUUM');
  }
}
