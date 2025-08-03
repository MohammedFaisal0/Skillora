import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import 'notification_service.dart';

class PointsService {
  // إضافة نقاط للمستخدم
  static Future<bool> addPoints({
    required int userId,
    required int points,
    String? reason,
  }) async {
    final db = await AppDatabase.database;
    try {
      // جلب النقاط الحالية
      final currentPoints = await getUserPoints(userId);
      final currentLevel = getUserLevel(currentPoints);

      await db.rawUpdate(
        '''
        UPDATE Users 
        SET total_points = total_points + ? 
        WHERE user_id = ?
      ''',
        [points, userId],
      );

      // التحقق من الوصول لمستوى جديد
      final newPoints = currentPoints + points;
      final newLevel = getUserLevel(newPoints);

      if (newLevel != currentLevel) {
        // إرسال إشعار الوصول لمستوى جديد
        await NotificationService.sendLevelUpNotification(
          userId: userId,
          newLevel: newLevel,
        );
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  // خصم نقاط من المستخدم
  static Future<bool> deductPoints({
    required int userId,
    required int points,
    String? reason,
  }) async {
    final db = await AppDatabase.database;
    try {
      // التحقق من أن المستخدم لديه نقاط كافية
      final userResult = await db.query(
        'Users',
        columns: ['total_points'],
        where: 'user_id = ?',
        whereArgs: [userId],
      );

      if (userResult.isNotEmpty) {
        final currentPoints = userResult.first['total_points'] as int;
        if (currentPoints >= points) {
          await db.rawUpdate(
            '''
            UPDATE Users 
            SET total_points = total_points - ? 
            WHERE user_id = ?
          ''',
            [points, userId],
          );
          return true;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // جلب نقاط المستخدم
  static Future<int> getUserPoints(int userId) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Users',
      columns: ['total_points'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    if (result.isNotEmpty) {
      return result.first['total_points'] as int;
    }
    return 0;
  }

  // جلب مستوى المستخدم بناءً على النقاط
  static String getUserLevel(int points) {
    if (points >= 1000) return 'خبير';
    if (points >= 750) return 'متقدم';
    if (points >= 500) return 'متوسط';
    if (points >= 250) return 'مبتدئ';
    return 'جديد';
  }

  // جلب النقاط المطلوبة للمستوى التالي
  static int getNextLevelPoints(int currentPoints) {
    if (currentPoints < 250) return 250;
    if (currentPoints < 500) return 500;
    if (currentPoints < 750) return 750;
    if (currentPoints < 1000) return 1000;
    return currentPoints; // المستخدم في أعلى مستوى
  }

  // حساب نسبة التقدم للمستوى التالي
  static double getLevelProgress(int currentPoints) {
    final nextLevelPoints = getNextLevelPoints(currentPoints);
    final currentLevelPoints = _getCurrentLevelPoints(currentPoints);
    final pointsInCurrentLevel = currentPoints - currentLevelPoints;
    final pointsNeededForNextLevel = nextLevelPoints - currentLevelPoints;

    if (pointsNeededForNextLevel <= 0) return 1.0;
    return pointsInCurrentLevel / pointsNeededForNextLevel;
  }

  // جلب نقاط بداية المستوى الحالي
  static int _getCurrentLevelPoints(int points) {
    if (points >= 1000) return 1000;
    if (points >= 750) return 750;
    if (points >= 500) return 500;
    if (points >= 250) return 250;
    return 0;
  }

  // جلب إحصائيات النقاط
  static Future<Map<String, dynamic>> getPointsStats(int userId) async {
    final db = await AppDatabase.database;

    try {
      // جلب النقاط الإجمالية
      final totalPoints = await getUserPoints(userId);

      // جلب النقاط المكتسبة من التحديات
      final earnedPointsResult = await db.rawQuery(
        '''
        SELECT SUM(points_earned) as total FROM UserChallenges 
        WHERE user_id = ?
      ''',
        [userId],
      );
      final earnedPoints = earnedPointsResult.first['total'] as int? ?? 0;

      // جلب عدد التحديات المكتملة
      final completedChallengesResult = await db.rawQuery(
        '''
        SELECT COUNT(*) as count FROM UserChallenges 
        WHERE user_id = ?
      ''',
        [userId],
      );
      final completedChallenges =
          completedChallengesResult.first['count'] as int;

      // حساب متوسط النقاط لكل تحدي
      final averagePointsPerChallenge = completedChallenges > 0
          ? earnedPoints / completedChallenges
          : 0;

      // جلب النقاط المكتسبة في الأسبوع الماضي
      final weekAgo = DateTime.now()
          .subtract(const Duration(days: 7))
          .toIso8601String()
          .split('T')[0];
      final weeklyPointsResult = await db.rawQuery(
        '''
        SELECT SUM(points_earned) as total FROM UserChallenges 
        WHERE user_id = ? AND DATE(completion_date) >= ?
      ''',
        [userId, weekAgo],
      );
      final weeklyPoints = weeklyPointsResult.first['total'] as int? ?? 0;

      // جلب النقاط المكتسبة في الشهر الماضي
      final monthAgo = DateTime.now()
          .subtract(const Duration(days: 30))
          .toIso8601String()
          .split('T')[0];
      final monthlyPointsResult = await db.rawQuery(
        '''
        SELECT SUM(points_earned) as total FROM UserChallenges 
        WHERE user_id = ? AND DATE(completion_date) >= ?
      ''',
        [userId, monthAgo],
      );
      final monthlyPoints = monthlyPointsResult.first['total'] as int? ?? 0;

      return {
        'totalPoints': totalPoints,
        'earnedPoints': earnedPoints,
        'completedChallenges': completedChallenges,
        'averagePointsPerChallenge': averagePointsPerChallenge.round(),
        'weeklyPoints': weeklyPoints,
        'monthlyPoints': monthlyPoints,
        'currentLevel': getUserLevel(totalPoints),
        'nextLevelPoints': getNextLevelPoints(totalPoints),
        'levelProgress': getLevelProgress(totalPoints),
      };
    } catch (e) {
      return {
        'totalPoints': 0,
        'earnedPoints': 0,
        'completedChallenges': 0,
        'averagePointsPerChallenge': 0,
        'weeklyPoints': 0,
        'monthlyPoints': 0,
        'currentLevel': 'جديد',
        'nextLevelPoints': 250,
        'levelProgress': 0.0,
      };
    }
  }

  // جلب أفضل المستخدمين (للوحة المتصدرين)
  static Future<List<Map<String, dynamic>>> getTopUsers({
    int limit = 10,
  }) async {
    final db = await AppDatabase.database;

    final result = await db.rawQuery(
      '''
      SELECT user_id, username, total_points
      FROM Users
      ORDER BY total_points DESC
      LIMIT ?
    ''',
      [limit],
    );

    return result;
  }

  // جلب المكافآت المتاحة
  static List<Map<String, dynamic>> getAvailableRewards() {
    return [
      {
        'id': 1,
        'name': 'شهادة المبتدئ',
        'description': 'شهادة إتمام المستوى المبتدئ',
        'pointsRequired': 250,
        'icon': '🎓',
      },
      {
        'id': 2,
        'name': 'شهادة المتوسط',
        'description': 'شهادة إتمام المستوى المتوسط',
        'pointsRequired': 500,
        'icon': '🏆',
      },
      {
        'id': 3,
        'name': 'شهادة المتقدم',
        'description': 'شهادة إتمام المستوى المتقدم',
        'pointsRequired': 750,
        'icon': '👑',
      },
      {
        'id': 4,
        'name': 'شهادة الخبير',
        'description': 'شهادة إتمام المستوى الخبير',
        'pointsRequired': 1000,
        'icon': '💎',
      },
    ];
  }

  // التحقق من إمكانية الحصول على مكافأة
  static bool canClaimReward(int userPoints, int rewardPointsRequired) {
    return userPoints >= rewardPointsRequired;
  }
}
