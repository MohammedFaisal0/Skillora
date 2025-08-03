import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/notification.dart';

class NotificationService {
  // إرسال إشعار جديد
  static Future<bool> sendNotification({
    required int userId,
    required String content,
    String? date,
  }) async {
    final db = await AppDatabase.database;
    try {
      await db.insert('Notifications', {
        'user_id': userId,
        'content': content,
        'date': date ?? DateTime.now().toIso8601String(),
        'is_read': 0,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // جلب جميع إشعارات المستخدم
  static Future<List<AppNotification>> getUserNotifications(int userId) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
    return result.map((map) => AppNotification.fromMap(map)).toList();
  }

  // جلب الإشعارات غير المقروءة
  static Future<List<AppNotification>> getUnreadNotifications(
    int userId,
  ) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Notifications',
      where: 'user_id = ? AND is_read = 0',
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
    return result.map((map) => AppNotification.fromMap(map)).toList();
  }

  // تحديث حالة القراءة
  static Future<bool> markAsRead(int notificationId) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.update(
        'Notifications',
        {'is_read': 1},
        where: 'notification_id = ?',
        whereArgs: [notificationId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // تحديث جميع الإشعارات كمقروءة
  static Future<bool> markAllAsRead(int userId) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.update(
        'Notifications',
        {'is_read': 1},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // حذف إشعار
  static Future<bool> deleteNotification(int notificationId) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.delete(
        'Notifications',
        where: 'notification_id = ?',
        whereArgs: [notificationId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // حذف جميع إشعارات المستخدم
  static Future<bool> deleteAllNotifications(int userId) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.delete(
        'Notifications',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // جلب عدد الإشعارات غير المقروءة
  static Future<int> getUnreadCount(int userId) async {
    final db = await AppDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) as count FROM Notifications 
      WHERE user_id = ? AND is_read = 0
    ''',
      [userId],
    );
    return result.first['count'] as int;
  }

  // إرسال إشعار تحفيزي عند إكمال تحدي
  static Future<bool> sendChallengeCompletionNotification({
    required int userId,
    required String challengeTitle,
    int pointsEarned = 50,
  }) async {
    final content =
        '🎉 مبروك! لقد أكملت تحدي "$challengeTitle" وحصلت على $pointsEarned نقطة. استمر في التقدم!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تحفيزي عند الوصول لمستوى جديد
  static Future<bool> sendLevelUpNotification({
    required int userId,
    required String newLevel,
  }) async {
    final content =
        '🏆 مبروك! لقد وصلت لمستوى "$newLevel". أنت تتقدم بشكل رائع!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تذكير بالتحدي اليومي
  static Future<bool> sendDailyChallengeReminder({
    required int userId,
    required String username,
  }) async {
    final content =
        '🌅 مرحباً $username! لا تنسى إكمال تحدي اليوم للحصول على نقاط جديدة!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تحفيزي عند الوصول لهدف
  static Future<bool> sendGoalAchievementNotification({
    required int userId,
    required String goal,
  }) async {
    final content = '🎯 مبروك! لقد حققت هدفك: $goal. أنت رائع!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تحفيزي أسبوعي
  static Future<bool> sendWeeklyMotivationNotification({
    required int userId,
    required String username,
    int weeklyChallenges = 0,
  }) async {
    final content =
        '📊 $username، لقد أكملت $weeklyChallenges تحدي هذا الأسبوع! استمر في التقدم نحو أهدافك!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تحفيزي عند اختيار مهارات جديدة
  static Future<bool> sendSkillSelectionNotification({
    required int userId,
    int skillsCount = 0,
  }) async {
    final content =
        '🎓 مبروك! لقد اخترت $skillsCount مهارة جديدة. ابدأ رحلة التعلم!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تحفيزي عند الوصول لسلسلة أيام نشطة
  static Future<bool> sendStreakNotification({
    required int userId,
    required int streakDays,
  }) async {
    final content =
        '🔥 مذهل! لقد حافظت على نشاطك لمدة $streakDays يوم متتالي! استمر في التقدم!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار إكمال مهارة
  static Future<bool> sendSkillCompletionNotification({
    required int userId,
    required String skillName,
  }) async {
    final content =
        '🎓 مبروك! لقد أكملت جميع تحديات مهارة "$skillName" بنجاح! مهارة جديدة أضيفت لسجل إنجازاتك!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تحفيزي عند الوصول لعدد معين من النقاط
  static Future<bool> sendPointsMilestoneNotification({
    required int userId,
    required int points,
  }) async {
    final content = '⭐ مبروك! لقد وصلت لـ $points نقطة! أنت تتقدم بشكل رائع!';
    return await sendNotification(userId: userId, content: content);
  }

  // إرسال إشعار تحفيزي عند إكمال جميع تحديات الأسبوع
  static Future<bool> sendPerfectWeekNotification({
    required int userId,
    required String username,
  }) async {
    final content =
        '🌟 $username، لقد أكملت جميع تحديات الأسبوع! أنت رائع في الالتزام والتفوق!';
    return await sendNotification(userId: userId, content: content);
  }
}
