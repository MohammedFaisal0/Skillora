import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class AppDatabase {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    // تحديد مسار قاعدة البيانات
    String path = join(await getDatabasesPath(), 'skillora.db');
    // فتح أو إنشاء قاعدة البيانات
    _database = await openDatabase(
      path,
      version: 1,
      singleInstance: true, // منع فتح قاعدة البيانات عدة مرات
      onCreate: (db, version) async {
        // إنشاء الجداول حسب التصميم
        await db.execute('''
          CREATE TABLE Users (
            user_id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL UNIQUE,
            email TEXT NOT NULL UNIQUE,
            password TEXT NOT NULL,
            age INTEGER,
            gender TEXT,
            total_points INTEGER DEFAULT 0
          );
        ''');
        await db.execute('''
          CREATE TABLE Admins (
            admin_id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL UNIQUE,
            username TEXT NOT NULL UNIQUE,
            email TEXT NOT NULL UNIQUE,
            password TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES Users(user_id)
          );
        ''');
        await db.execute('''
          CREATE TABLE Skills (
            skill_id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            description TEXT
          );
        ''');
        await db.execute('''
          CREATE TABLE Challenges (
            challenge_id INTEGER PRIMARY KEY AUTOINCREMENT,
            skill_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            date TEXT NOT NULL,
            FOREIGN KEY (skill_id) REFERENCES Skills(skill_id)
          );
        ''');
        await db.execute('''
          CREATE TABLE UserSkills (
            user_id INTEGER NOT NULL,
            skill_id INTEGER NOT NULL,
            selection_date TEXT NOT NULL,
            PRIMARY KEY (user_id, skill_id),
            FOREIGN KEY (user_id) REFERENCES Users(user_id),
            FOREIGN KEY (skill_id) REFERENCES Skills(skill_id)
          );
        ''');
        await db.execute('''
          CREATE TABLE UserChallenges (
            user_id INTEGER NOT NULL,
            challenge_id INTEGER NOT NULL,
            completion_date TEXT NOT NULL,
            points_earned INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (user_id, challenge_id),
            FOREIGN KEY (user_id) REFERENCES Users(user_id),
            FOREIGN KEY (challenge_id) REFERENCES Challenges(challenge_id)
          );
        ''');
        await db.execute('''
          CREATE TABLE Progress (
            progress_id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            challenges_completed INTEGER NOT NULL DEFAULT 0,
            days_active INTEGER NOT NULL DEFAULT 0,
            last_updated TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES Users(user_id)
          );
        ''');
        await db.execute('''
          CREATE TABLE Notifications (
            notification_id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            content TEXT NOT NULL,
            date TEXT NOT NULL,
            is_read INTEGER DEFAULT 0,
            FOREIGN KEY (user_id) REFERENCES Users(user_id)
          );
        ''');
      },
    );
    return _database!;
  }

  // إعادة تشغيل قاعدة البيانات في حالة القفل
  static Future<void> resetDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
