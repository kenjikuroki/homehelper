import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../../features/agency/data/models/agency.dart';
import '../../features/user/data/models/user_model.dart';
import '../../features/visit_record/data/models/visit_record.dart';
import '../../features/schedule/data/models/schedule.dart';

/// ローカルDBのヘルパークラス（SQLite）
class DatabaseHelper {
  static const String _dbName = 'helper_note.db';
  static const int _dbVersion = 2;

  // テーブル名
  static const String tableAgency = 'agencies';
  static const String tableUser = 'users';
  static const String tableVisitRecord = 'visit_records';
  static const String tableSchedule = 'schedules';

  // シングルトン
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// DBの初期化
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// テーブル作成
  Future<void> _onCreate(Database db, int version) async {
    // 事業所テーブル
    await db.execute('''
      CREATE TABLE $tableAgency (
        id       INTEGER PRIMARY KEY AUTOINCREMENT,
        name     TEXT    NOT NULL,
        color_hex TEXT   NOT NULL,
        phone    TEXT,
        note     TEXT
      )
    ''');

    // 利用者テーブル
    await db.execute('''
      CREATE TABLE $tableUser (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT    NOT NULL,
        name_kana  TEXT,
        birth_date TEXT,
        address    TEXT,
        note       TEXT,
        agency_id  INTEGER REFERENCES $tableAgency(id) ON DELETE SET NULL,
        created_at TEXT    NOT NULL
      )
    ''');

    // 訪問記録テーブル
    await db.execute('''
      CREATE TABLE $tableVisitRecord (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id     INTEGER NOT NULL REFERENCES $tableUser(id) ON DELETE CASCADE,
        agency_id   INTEGER NOT NULL REFERENCES $tableAgency(id) ON DELETE CASCADE,
        visit_date  TEXT    NOT NULL,
        start_time  TEXT,
        end_time    TEXT,
        services    TEXT,
        temperature REAL,
        bp_upper    INTEGER,
        bp_lower    INTEGER,
        pulse       INTEGER,
        spo2        INTEGER,
        weight      REAL,
        medication  TEXT,
        memo        TEXT,
        manual_income INTEGER,
        created_at  TEXT    NOT NULL,
        updated_at  TEXT    NOT NULL
      )
    ''');

    // スケジュールテーブル
    await db.execute('''
      CREATE TABLE $tableSchedule (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id      INTEGER NOT NULL REFERENCES $tableUser(id) ON DELETE CASCADE,
        agency_id    INTEGER NOT NULL REFERENCES $tableAgency(id) ON DELETE CASCADE,
        date         TEXT    NOT NULL,
        start_time   TEXT,
        end_time     TEXT,
        label        TEXT,
        is_completed INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// マイグレーション
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // 訪問記録に手動収入カラムを追加
      await db.execute('ALTER TABLE $tableVisitRecord ADD COLUMN manual_income INTEGER');
    }
  }

  // ─────────────────────────────────────────
  // Agency CRUD
  // ─────────────────────────────────────────

  /// 事業所を全件取得
  Future<List<Agency>> getAllAgencies() async {
    final db = await database;
    final maps = await db.query(tableAgency, orderBy: 'id ASC');
    return maps.map(Agency.fromMap).toList();
  }

  /// 事業所を1件取得
  Future<Agency?> getAgency(int id) async {
    final db = await database;
    final maps = await db.query(tableAgency, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Agency.fromMap(maps.first);
  }

  /// 事業所を追加
  Future<int> insertAgency(Agency agency) async {
    final db = await database;
    return db.insert(tableAgency, agency.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 事業所を更新
  Future<int> updateAgency(Agency agency) async {
    final db = await database;
    return db.update(tableAgency, agency.toMap(),
        where: 'id = ?', whereArgs: [agency.id]);
  }

  /// 事業所を削除
  Future<int> deleteAgency(int id) async {
    final db = await database;
    return db.delete(tableAgency, where: 'id = ?', whereArgs: [id]);
  }

  // ─────────────────────────────────────────
  // UserModel CRUD
  // ─────────────────────────────────────────

  /// 利用者を全件取得
  Future<List<UserModel>> getAllUsers() async {
    final db = await database;
    final maps = await db.query(tableUser, orderBy: 'name_kana ASC');
    return maps.map(UserModel.fromMap).toList();
  }

  /// 利用者を1件取得
  Future<UserModel?> getUser(int id) async {
    final db = await database;
    final maps = await db.query(tableUser, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return UserModel.fromMap(maps.first);
  }

  /// 事業所別に利用者を取得
  Future<List<UserModel>> getUsersByAgency(int agencyId) async {
    final db = await database;
    final maps = await db.query(tableUser,
        where: 'agency_id = ?', whereArgs: [agencyId], orderBy: 'name_kana ASC');
    return maps.map(UserModel.fromMap).toList();
  }

  /// 利用者を追加
  Future<int> insertUser(UserModel user) async {
    final db = await database;
    return db.insert(tableUser, user.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 利用者を更新
  Future<int> updateUser(UserModel user) async {
    final db = await database;
    return db.update(tableUser, user.toMap(),
        where: 'id = ?', whereArgs: [user.id]);
  }

  /// 利用者を削除
  Future<int> deleteUser(int id) async {
    final db = await database;
    return db.delete(tableUser, where: 'id = ?', whereArgs: [id]);
  }

  // ─────────────────────────────────────────
  // VisitRecord CRUD
  // ─────────────────────────────────────────

  /// 訪問記録を全件取得
  Future<List<VisitRecord>> getAllVisitRecords() async {
    final db = await database;
    final maps = await db.query(tableVisitRecord, orderBy: 'visit_date DESC');
    return maps.map(VisitRecord.fromMap).toList();
  }

  /// 利用者別に訪問記録を取得
  Future<List<VisitRecord>> getVisitRecordsByUser(int userId) async {
    final db = await database;
    final maps = await db.query(tableVisitRecord,
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'visit_date DESC');
    return maps.map(VisitRecord.fromMap).toList();
  }

  /// 日付範囲で訪問記録を取得
  Future<List<VisitRecord>> getVisitRecordsByDateRange(
      String fromDate, String toDate) async {
    final db = await database;
    final maps = await db.query(tableVisitRecord,
        where: 'visit_date BETWEEN ? AND ?',
        whereArgs: [fromDate, toDate],
        orderBy: 'visit_date DESC');
    return maps.map(VisitRecord.fromMap).toList();
  }

  /// 訪問記録を1件取得
  Future<VisitRecord?> getVisitRecord(int id) async {
    final db = await database;
    final maps =
        await db.query(tableVisitRecord, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return VisitRecord.fromMap(maps.first);
  }

  /// 訪問記録を追加
  Future<int> insertVisitRecord(VisitRecord record) async {
    final db = await database;
    return db.insert(tableVisitRecord, record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 訪問記録を更新
  Future<int> updateVisitRecord(VisitRecord record) async {
    final db = await database;
    return db.update(tableVisitRecord, record.toMap(),
        where: 'id = ?', whereArgs: [record.id]);
  }

  /// 訪問記録を削除
  Future<int> deleteVisitRecord(int id) async {
    final db = await database;
    return db.delete(tableVisitRecord, where: 'id = ?', whereArgs: [id]);
  }

  // ─────────────────────────────────────────
  // Schedule CRUD
  // ─────────────────────────────────────────

  /// スケジュールを全件取得
  Future<List<Schedule>> getAllSchedules() async {
    final db = await database;
    final maps = await db.query(tableSchedule, orderBy: 'date ASC, start_time ASC');
    return maps.map(Schedule.fromMap).toList();
  }

  /// 指定日のスケジュールを取得
  Future<List<Schedule>> getSchedulesByDate(String date) async {
    final db = await database;
    final maps = await db.query(tableSchedule,
        where: 'date = ?', whereArgs: [date], orderBy: 'start_time ASC');
    return maps.map(Schedule.fromMap).toList();
  }

  /// 日付範囲でスケジュールを取得
  Future<List<Schedule>> getSchedulesByDateRange(
      String fromDate, String toDate) async {
    final db = await database;
    final maps = await db.query(tableSchedule,
        where: 'date BETWEEN ? AND ?',
        whereArgs: [fromDate, toDate],
        orderBy: 'date ASC, start_time ASC');
    return maps.map(Schedule.fromMap).toList();
  }

  /// スケジュールを追加
  Future<int> insertSchedule(Schedule schedule) async {
    final db = await database;
    return db.insert(tableSchedule, schedule.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// スケジュールを更新
  Future<int> updateSchedule(Schedule schedule) async {
    final db = await database;
    return db.update(tableSchedule, schedule.toMap(),
        where: 'id = ?', whereArgs: [schedule.id]);
  }

  /// スケジュールの完了状態を切り替え
  Future<int> toggleScheduleCompleted(int id, bool isCompleted) async {
    final db = await database;
    return db.update(tableSchedule, {'is_completed': isCompleted ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  /// スケジュールを削除
  Future<int> deleteSchedule(int id) async {
    final db = await database;
    return db.delete(tableSchedule, where: 'id = ?', whereArgs: [id]);
  }

  /// 利用者の「未完了」スケジュールの事業所を一括更新する（事業所変更時の同期用）
  Future<int> updateSchedulesAgency(int userId, int newAgencyId) async {
    final db = await database;
    return db.update(
      tableSchedule,
      {'agency_id': newAgencyId},
      where: 'user_id = ? AND is_completed = 0',
      whereArgs: [userId],
    );
  }

  /// DBを閉じる（テスト・デバッグ用）
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
