import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/reminder.dart';

/// 本地数据库服务：只负责数据的增删改查，不碰 UI 和通知
class DbHelper {
  static final DbHelper _instance = DbHelper._internal();
  factory DbHelper() => _instance;
  DbHelper._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _openDb();
    return _db!;
  }

  Future<Database> _openDb() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'reminder.db'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE reminders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            trigger_time INTEGER NOT NULL,
            repeat_rule TEXT NOT NULL DEFAULT 'none',
            custom_weekdays TEXT NOT NULL DEFAULT '',
            popup_enabled INTEGER NOT NULL DEFAULT 1,
            notification_enabled INTEGER NOT NULL DEFAULT 0,
            vibration_enabled INTEGER NOT NULL DEFAULT 0,
            fullscreen_enabled INTEGER NOT NULL DEFAULT 0,
            is_done INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // v1 -> v2：新增全屏弹窗开关列（旧用户数据保留，默认关闭）
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE reminders ADD COLUMN fullscreen_enabled INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
      version: 2,
    );
  }

  /// 查全部，按触发时间从近到远
  Future<List<Reminder>> queryAll() async {
    final db = await database;
    final maps = await db.query('reminders', orderBy: 'trigger_time ASC');
    return maps.map((m) => Reminder.fromMap(m)).toList();
  }

  /// 新增，返回新记录 id
  Future<int> insert(Reminder reminder) async {
    final db = await database;
    return db.insert('reminders', reminder.toMap());
  }

  /// 更新（标记完成、稍后提醒、编辑都走这里）
  Future<int> update(Reminder reminder) async {
    final db = await database;
    return db.update(
      'reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
  }

  /// 删除
  Future<int> delete(int id) async {
    final db = await database;
    return db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }
}
