import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/challenge.dart';
import '../models/skill.dart';
import 'notification_service.dart';
import 'skill_service.dart';

class ChallengeService {
  // جلب التحدي اليومي لمستخدم معين
  static Future<Challenge?> getDailyChallenge({
    required int userId,
    required String date,
  }) async {
    final db = await AppDatabase.database;

    try {
      print('البحث عن التحدي اليومي للمستخدم: $userId');

      // التحقق من وجود مهارات مختارة أولاً
      final selectedSkills = await db.rawQuery(
        '''
        SELECT s.* FROM Skills s
        INNER JOIN UserSkills us ON s.skill_id = us.skill_id
        WHERE us.user_id = ?
        ''',
        [userId],
      );

      print('عدد المهارات المختارة: ${selectedSkills.length}');

      // إذا لم تكن هناك مهارات مختارة، ارجع null
      if (selectedSkills.isEmpty) {
        print('لا توجد مهارات مختارة للمستخدم');
        return null;
      }

      // جلب التحدي اليومي بناءً على المهارات المختارة للمستخدم
      // نبحث عن التحديات المتاحة (غير مكتملة) للمهارات المختارة
      final result = await db.rawQuery(
        '''
        SELECT c.* FROM Challenges c
        INNER JOIN Skills s ON c.skill_id = s.skill_id
        INNER JOIN UserSkills us ON s.skill_id = us.skill_id
        WHERE us.user_id = ? 
        AND c.challenge_id NOT IN (
          SELECT uc.challenge_id FROM UserChallenges uc WHERE uc.user_id = ?
        )
        ORDER BY c.challenge_id ASC
        LIMIT 1
        ''',
        [userId, userId],
      );

      print('عدد التحديات المتاحة: ${result.length}');

      if (result.isNotEmpty) {
        final challenge = Challenge.fromMap(result.first);
        print('تم العثور على التحدي: ${challenge.title}');
        return challenge;
      } else {
        print('لا توجد تحديات متاحة');
        return null;
      }
    } catch (e) {
      print('خطأ في جلب التحدي اليومي: $e');
      return null;
    }
  }

  // جلب جميع التحديات لمهارة معينة
  static Future<List<Challenge>> getChallengesForSkill(int skillId) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Challenges',
      where: 'skill_id = ?',
      whereArgs: [skillId],
      orderBy: 'date DESC',
    );
    return result.map((map) => Challenge.fromMap(map)).toList();
  }

  // جلب جميع التحديات
  static Future<List<Challenge>> getAllChallenges() async {
    final db = await AppDatabase.database;
    final result = await db.query('Challenges', orderBy: 'title ASC');
    return result.map((map) => Challenge.fromMap(map)).toList();
  }

  // جلب التحديات المتاحة لمستخدم معين (غير مكتملة)
  static Future<List<Challenge>> getAvailableChallengesForUser(
      int userId) async {
    final db = await AppDatabase.database;

    final result = await db.rawQuery(
      '''
      SELECT c.* FROM Challenges c
      INNER JOIN Skills s ON c.skill_id = s.skill_id
      INNER JOIN UserSkills us ON s.skill_id = us.skill_id
      WHERE us.user_id = ? 
      AND c.challenge_id NOT IN (
        SELECT uc.challenge_id FROM UserChallenges uc WHERE uc.user_id = ?
      )
      ORDER BY c.skill_id ASC, c.challenge_id ASC
    ''',
      [userId, userId],
    );

    return result.map((map) => Challenge.fromMap(map)).toList();
  }

  // جلب التحديات المكتملة لمستخدم معين
  static Future<List<Challenge>> getCompletedChallengesForUser(
      int userId) async {
    final db = await AppDatabase.database;

    final result = await db.rawQuery(
      '''
      SELECT c.* FROM Challenges c
      INNER JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id
      INNER JOIN Skills s ON c.skill_id = s.skill_id
      INNER JOIN UserSkills us ON s.skill_id = us.skill_id
      WHERE uc.user_id = ? AND us.user_id = ?
      ORDER BY uc.completion_date DESC
    ''',
      [userId, userId],
    );

    return result.map((map) => Challenge.fromMap(map)).toList();
  }

  // جلب التحدي بواسطة المعرف
  static Future<Challenge?> getChallengeById(int challengeId) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Challenges',
      where: 'challenge_id = ?',
      whereArgs: [challengeId],
    );
    if (result.isNotEmpty) {
      return Challenge.fromMap(result.first);
    }
    return null;
  }

  // إكمال تحدي (وضع علامة كمكتمل)
  static Future<bool> completeChallenge({
    required int userId,
    required int challengeId,
    int pointsEarned = 50, // نقاط افتراضية للتحدي
  }) async {
    final db = await AppDatabase.database;

    try {
      print('بدء إكمال التحدي للمستخدم: $userId، التحدي: $challengeId');

      // التحقق من أن التحدي لم يكتمل مسبقاً
      final existingCompletion = await db.query(
        'UserChallenges',
        where: 'user_id = ? AND challenge_id = ?',
        whereArgs: [userId, challengeId],
      );

      if (existingCompletion.isNotEmpty) {
        print('التحدي مكتمل مسبقاً');
        return true; // نجح لأنه مكتمل بالفعل
      }

      // بدء معاملة لضمان الاتساق
      await db.transaction((txn) async {
        // إدراج في جدول UserChallenges
        await txn.insert('UserChallenges', {
          'user_id': userId,
          'challenge_id': challengeId,
          'completion_date': DateTime.now().toIso8601String(),
          'points_earned': pointsEarned,
        });

        print('تم إدراج التحدي في UserChallenges');

        // تحديث نقاط المستخدم
        await txn.rawUpdate(
          '''
          UPDATE Users 
          SET total_points = total_points + ? 
          WHERE user_id = ?
        ''',
          [pointsEarned, userId],
        );

        print('تم تحديث نقاط المستخدم');

        // تحديث أو إنشاء سجل التقدم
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
          print('تم تحديث التقدم الموجود');
        } else {
          // إنشاء سجل تقدم جديد
          await txn.insert('Progress', {
            'user_id': userId,
            'challenges_completed': 1,
            'days_active': 1,
            'last_updated': DateTime.now().toIso8601String(),
          });
          print('تم إنشاء سجل تقدم جديد');
        }
      });

      // إرسال إشعار إكمال التحدي (خارج المعاملة)
      try {
        final challenge = await getChallengeById(challengeId);
        if (challenge != null) {
          await NotificationService.sendChallengeCompletionNotification(
            userId: userId,
            challengeTitle: challenge.title,
            pointsEarned: pointsEarned,
          );
          print('تم إرسال إشعار إكمال التحدي');
        }
      } catch (e) {
        print('خطأ في إرسال الإشعار: $e');
      }

      // التحقق من المهارات المكتملة (خارج المعاملة)
      try {
        await SkillService.checkAndRemoveCompletedSkills(userId);
        print('تم التحقق من المهارات المكتملة');
      } catch (e) {
        print('خطأ في التحقق من المهارات: $e');
      }

      print('تم إكمال التحدي بنجاح');
      return true;
    } catch (e) {
      print('خطأ في إكمال التحدي: $e');
      return false;
    }
  }

  // التحقق من إكمال تحدي
  static Future<bool> isChallengeCompleted({
    required int userId,
    required int challengeId,
  }) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'UserChallenges',
      where: 'user_id = ? AND challenge_id = ?',
      whereArgs: [userId, challengeId],
    );
    return result.isNotEmpty;
  }

  // إضافة تحدي جديد (للمسؤول)
  static Future<int?> addChallenge({
    required int skillId,
    required String title,
    required String description,
    required String date,
  }) async {
    final db = await AppDatabase.database;
    try {
      int challengeId = await db.insert('Challenges', {
        'skill_id': skillId,
        'title': title,
        'description': description,
        'date': date,
      });
      return challengeId;
    } catch (e) {
      return null;
    }
  }

  // تحديث تحدي (للمسؤول)
  static Future<bool> updateChallenge({
    required int challengeId,
    required int skillId,
    required String title,
    required String description,
    required String date,
  }) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.update(
        'Challenges',
        {
          'skill_id': skillId,
          'title': title,
          'description': description,
          'date': date,
        },
        where: 'challenge_id = ?',
        whereArgs: [challengeId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // حذف تحدي (للمسؤول)
  static Future<bool> deleteChallenge(int challengeId) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.delete(
        'Challenges',
        where: 'challenge_id = ?',
        whereArgs: [challengeId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // جلب التحديات المكتملة لمستخدم
  static Future<List<Challenge>> getUserCompletedChallenges(int userId) async {
    final db = await AppDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT c.* FROM Challenges c
      INNER JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id
      WHERE uc.user_id = ?
      ORDER BY uc.completion_date DESC
    ''',
      [userId],
    );
    return result.map((map) => Challenge.fromMap(map)).toList();
  }

  // جلب التحديات المكتملة لمستخدم في تاريخ معين
  static Future<List<Challenge>> getUserCompletedChallengesByDate({
    required int userId,
    required String date,
  }) async {
    final db = await AppDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT c.* FROM Challenges c
      INNER JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id
      WHERE uc.user_id = ? AND DATE(uc.completion_date) = ?
      ORDER BY uc.completion_date DESC
    ''',
      [userId, date],
    );
    return result.map((map) => Challenge.fromMap(map)).toList();
  }
}
