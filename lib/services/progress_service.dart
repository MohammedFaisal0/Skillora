import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/progress.dart';
import '../models/challenge.dart';
import '../models/skill.dart';

class ProgressService {
  // جلب أو إنشاء سجل التقدم لمستخدم
  static Future<Progress> getOrCreateProgress(int userId) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Progress',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    if (result.isNotEmpty) {
      return Progress.fromMap(result.first);
    } else {
      // إنشاء سجل تقدم جديد
      int progressId = await db.insert('Progress', {
        'user_id': userId,
        'challenges_completed': 0,
        'days_active': 0,
        'last_updated': DateTime.now().toIso8601String(),
      });
      return Progress(
        progressId: progressId,
        userId: userId,
        challengesCompleted: 0,
        daysActive: 0,
        lastUpdated: DateTime.now().toIso8601String(),
      );
    }
  }

  // تحديث التقدم عند إكمال تحدي
  static Future<bool> updateProgressOnChallengeCompletion(int userId) async {
    final db = await AppDatabase.database;
    try {
      await db.transaction((txn) async {
        final progressResult = await txn.query(
          'Progress',
          where: 'user_id = ?',
          whereArgs: [userId],
        );

        if (progressResult.isNotEmpty) {
          // تحديث التقدم الموجود
          await txn.update(
            'Progress',
            {
              'challenges_completed':
                  (progressResult.first['challenges_completed'] as int) + 1,
              'last_updated': DateTime.now().toIso8601String(),
            },
            where: 'user_id = ?',
            whereArgs: [userId],
          );
        } else {
          // إنشاء سجل تقدم جديد
          await txn.insert('Progress', {
            'user_id': userId,
            'challenges_completed': 1,
            'days_active': 1,
            'last_updated': DateTime.now().toIso8601String(),
          });
        }
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // جلب إحصائيات التقدم الشاملة
  static Future<Map<String, dynamic>> getProgressStats(int userId) async {
    final db = await AppDatabase.database;

    try {
      // جلب التقدم الأساسي
      final progress = await getOrCreateProgress(userId);

      // جلب عدد التحديات المكتملة
      final completedChallengesResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM UserChallenges 
        WHERE user_id = ?
      ''', [userId]);
      final completedChallenges =
          completedChallengesResult.first['count'] as int;

      // جلب عدد المهارات المختارة
      final selectedSkillsResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM UserSkills 
        WHERE user_id = ?
      ''', [userId]);
      final selectedSkills = selectedSkillsResult.first['count'] as int;

      // جلب عدد أيام النشاط (أيام مختلفة مع تحديات مكتملة)
      final activeDaysResult = await db.rawQuery('''
        SELECT COUNT(DISTINCT DATE(completion_date)) as count 
        FROM UserChallenges 
        WHERE user_id = ?
      ''', [userId]);
      final activeDays = activeDaysResult.first['count'] as int;

      // جلب النقاط الإجمالية
      final totalPointsResult = await db.rawQuery('''
        SELECT total_points FROM Users WHERE user_id = ?
      ''', [userId]);
      final totalPoints = totalPointsResult.isNotEmpty
          ? totalPointsResult.first['total_points'] as int
          : 0;

      // جلب النقاط المكتسبة من التحديات
      final earnedPointsResult = await db.rawQuery('''
        SELECT SUM(points_earned) as total FROM UserChallenges 
        WHERE user_id = ?
      ''', [userId]);
      final earnedPoints = earnedPointsResult.first['total'] as int? ?? 0;

      // حساب النسب المئوية
      final totalChallengesResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM Challenges c
        INNER JOIN Skills s ON c.skill_id = s.skill_id
        INNER JOIN UserSkills us ON s.skill_id = us.skill_id
        WHERE us.user_id = ?
      ''', [userId]);
      final totalChallenges = totalChallengesResult.first['count'] as int;

      final completionRate = totalChallenges > 0
          ? (completedChallenges / totalChallenges * 100).round()
          : 0;

      return {
        'progress': progress,
        'completedChallenges': completedChallenges,
        'selectedSkills': selectedSkills,
        'activeDays': activeDays,
        'totalPoints': totalPoints,
        'earnedPoints': earnedPoints,
        'totalChallenges': totalChallenges,
        'completionRate': completionRate,
      };
    } catch (e) {
      return {
        'progress': null,
        'completedChallenges': 0,
        'selectedSkills': 0,
        'activeDays': 0,
        'totalPoints': 0,
        'earnedPoints': 0,
        'totalChallenges': 0,
        'completionRate': 0,
      };
    }
  }

  // جلب التحديات المكتملة في الأسبوع الماضي
  static Future<List<Challenge>> getWeeklyCompletedChallenges(
      int userId) async {
    final db = await AppDatabase.database;
    final weekAgo = DateTime.now()
        .subtract(const Duration(days: 7))
        .toIso8601String()
        .split('T')[0];

    final result = await db.rawQuery('''
      SELECT c.* FROM Challenges c
      INNER JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id
      WHERE uc.user_id = ? AND DATE(uc.completion_date) >= ?
      ORDER BY uc.completion_date DESC
    ''', [userId, weekAgo]);

    return result.map((map) => Challenge.fromMap(map)).toList();
  }

  // جلب التحديات المكتملة في الشهر الماضي
  static Future<List<Challenge>> getMonthlyCompletedChallenges(
      int userId) async {
    final db = await AppDatabase.database;
    final monthAgo = DateTime.now()
        .subtract(const Duration(days: 30))
        .toIso8601String()
        .split('T')[0];

    final result = await db.rawQuery('''
      SELECT c.* FROM Challenges c
      INNER JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id
      WHERE uc.user_id = ? AND DATE(uc.completion_date) >= ?
      ORDER BY uc.completion_date DESC
    ''', [userId, monthAgo]);

    return result.map((map) => Challenge.fromMap(map)).toList();
  }

  // جلب أفضل المهارات أداءً
  static Future<List<Map<String, dynamic>>> getTopPerformingSkills(
      int userId) async {
    final db = await AppDatabase.database;

    final result = await db.rawQuery('''
      SELECT s.name, s.skill_id, COUNT(uc.challenge_id) as completed_count
      FROM Skills s
      INNER JOIN UserSkills us ON s.skill_id = us.skill_id
      LEFT JOIN Challenges c ON s.skill_id = c.skill_id
      LEFT JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id AND uc.user_id = ?
      WHERE us.user_id = ?
      GROUP BY s.skill_id, s.name
      ORDER BY completed_count DESC
    ''', [userId, userId]);

    return result;
  }

  // جلب سلسلة الأيام النشطة
  static Future<List<Map<String, dynamic>>> getActiveDaysStreak(
      int userId) async {
    final db = await AppDatabase.database;

    final result = await db.rawQuery('''
      SELECT DATE(completion_date) as date, COUNT(*) as challenges_count
      FROM UserChallenges
      WHERE user_id = ?
      GROUP BY DATE(completion_date)
      ORDER BY date DESC
      LIMIT 30
    ''', [userId]);

    return result;
  }

  // جلب النشاطات الحديثة للوحة التحكم
  static Future<List<Map<String, dynamic>>> getRecentActivities() async {
    final db = await AppDatabase.database;

    try {
      // جلب آخر 10 نشاطات من التحديات المكتملة
      final challengesResult = await db.rawQuery('''
        SELECT 
          u.username,
          c.title as challenge_title,
          uc.completion_date,
          uc.points_earned,
          'challenge_completed' as activity_type,
          'أكمل تحدي' as action_text
        FROM UserChallenges uc
        INNER JOIN Users u ON uc.user_id = u.user_id
        INNER JOIN Challenges c ON uc.challenge_id = c.challenge_id
        ORDER BY uc.completion_date DESC
        LIMIT 5
      ''');

      // جلب آخر 5 مستخدمين انضموا
      final newUsersResult = await db.rawQuery('''
        SELECT 
          username,
          'user_registered' as activity_type,
          'انضم للتطبيق' as action_text,
          'now' as completion_date
        FROM Users
        ORDER BY user_id DESC
        LIMIT 3
      ''');

      // دمج النتائج وترتيبها حسب التاريخ
      List<Map<String, dynamic>> allActivities = [];

      for (var activity in challengesResult) {
        allActivities.add({
          ...activity,
          'display_text':
              '${activity['username']} ${activity['action_text']} "${activity['challenge_title']}"',
          'icon': 'challenge',
        });
      }

      for (var activity in newUsersResult) {
        allActivities.add({
          ...activity,
          'display_text': '${activity['username']} ${activity['action_text']}',
          'icon': 'user',
        });
      }

      // ترتيب حسب التاريخ (الأحدث أولاً)
      allActivities.sort((a, b) {
        DateTime dateA = DateTime.parse(
            a['completion_date'] ?? DateTime.now().toIso8601String());
        DateTime dateB = DateTime.parse(
            b['completion_date'] ?? DateTime.now().toIso8601String());
        return dateB.compareTo(dateA);
      });

      return allActivities.take(8).toList(); // إرجاع آخر 8 نشاطات
    } catch (e) {
      return [];
    }
  }
}
