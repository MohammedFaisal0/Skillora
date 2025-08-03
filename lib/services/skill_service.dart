import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/skill.dart';
import 'notification_service.dart';

class SkillService {
  // جلب جميع المهارات المتاحة
  static Future<List<Skill>> getAllSkills() async {
    final db = await AppDatabase.database;
    final result = await db.query('Skills', orderBy: 'name ASC');
    return result.map((map) => Skill.fromMap(map)).toList();
  }

  // جلب مهارة بواسطة المعرف
  static Future<Skill?> getSkillById(int skillId) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Skills',
      where: 'skill_id = ?',
      whereArgs: [skillId],
    );
    if (result.isNotEmpty) {
      return Skill.fromMap(result.first);
    }
    return null;
  }

  // إضافة مهارة جديدة (للمسؤول)
  static Future<int?> addSkill({
    required String name,
    String? description,
  }) async {
    final db = await AppDatabase.database;
    try {
      int skillId = await db.insert('Skills', {
        'name': name,
        'description': description,
      });
      return skillId;
    } catch (e) {
      // إذا كان هناك خطأ (مثل تكرار اسم المهارة)
      return null;
    }
  }

  // تحديث مهارة (للمسؤول)
  static Future<bool> updateSkill({
    required int skillId,
    required String name,
    String? description,
  }) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.update(
        'Skills',
        {'name': name, 'description': description},
        where: 'skill_id = ?',
        whereArgs: [skillId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // حذف مهارة (للمسؤول)
  static Future<bool> deleteSkill(int skillId) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.delete(
        'Skills',
        where: 'skill_id = ?',
        whereArgs: [skillId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // ربط مهارة بمستخدم (اختيار مهارة)
  static Future<bool> selectSkillForUser({
    required int userId,
    required int skillId,
  }) async {
    final db = await AppDatabase.database;
    try {
      await db.insert('UserSkills', {
        'user_id': userId,
        'skill_id': skillId,
        'selection_date': DateTime.now().toIso8601String(),
      });

      // إرسال إشعار اختيار مهارة جديدة
      final selectedSkills = await getUserSelectedSkills(userId);
      await NotificationService.sendSkillSelectionNotification(
        userId: userId,
        skillsCount: selectedSkills.length,
      );

      return true;
    } catch (e) {
      // إذا كان هناك خطأ (مثل تكرار الاختيار)
      return false;
    }
  }

  // إلغاء ربط مهارة من مستخدم
  static Future<bool> unselectSkillForUser({
    required int userId,
    required int skillId,
  }) async {
    final db = await AppDatabase.database;
    try {
      int rowsAffected = await db.delete(
        'UserSkills',
        where: 'user_id = ? AND skill_id = ?',
        whereArgs: [userId, skillId],
      );
      return rowsAffected > 0;
    } catch (e) {
      return false;
    }
  }

  // جلب المهارات المختارة لمستخدم
  static Future<List<Skill>> getUserSelectedSkills(int userId) async {
    final db = await AppDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT s.* FROM Skills s
      INNER JOIN UserSkills us ON s.skill_id = us.skill_id
      WHERE us.user_id = ?
      ORDER BY s.name ASC
    ''',
      [userId],
    );
    return result.map((map) => Skill.fromMap(map)).toList();
  }

  // جلب المهارات غير المختارة لمستخدم
  static Future<List<Skill>> getUserUnselectedSkills(int userId) async {
    final db = await AppDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT s.* FROM Skills s
      WHERE s.skill_id NOT IN (
        SELECT us.skill_id FROM UserSkills us WHERE us.user_id = ?
      )
      ORDER BY s.name ASC
    ''',
      [userId],
    );
    return result.map((map) => Skill.fromMap(map)).toList();
  }

  // التحقق من المهارات المكتملة وإزالتها تلقائياً
  static Future<void> checkAndRemoveCompletedSkills(int userId) async {
    final db = await AppDatabase.database;

    try {
      print('بدء التحقق من المهارات المكتملة للمستخدم: $userId');

      // جلب جميع المهارات المختارة للمستخدم
      final selectedSkills = await getUserSelectedSkills(userId);
      print('عدد المهارات المختارة: ${selectedSkills.length}');

      for (final skill in selectedSkills) {
        try {
          // جلب جميع التحديات لهذه المهارة
          final allSkillChallenges = await db.query(
            'Challenges',
            where: 'skill_id = ?',
            whereArgs: [skill.skillId],
          );

          // جلب التحديات المكتملة لهذه المهارة
          final completedSkillChallenges = await db.rawQuery(
            '''
            SELECT c.* FROM Challenges c
            INNER JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id
            WHERE c.skill_id = ? AND uc.user_id = ?
            ''',
            [skill.skillId, userId],
          );

          print(
              'المهارة: ${skill.name} - التحديات الكلية: ${allSkillChallenges.length} - المكتملة: ${completedSkillChallenges.length}');

          // إذا تم إكمال جميع التحديات، قم بإزالة المهارة
          if (allSkillChallenges.length > 0 &&
              completedSkillChallenges.length >= allSkillChallenges.length) {
            print('إزالة المهارة المكتملة: ${skill.name}');

            await unselectSkillForUser(
              userId: userId,
              skillId: skill.skillId!,
            );

            // إرسال إشعار إكمال المهارة
            try {
              await NotificationService.sendSkillCompletionNotification(
                userId: userId,
                skillName: skill.name,
              );
              print('تم إرسال إشعار إكمال المهارة');
            } catch (e) {
              print('خطأ في إرسال إشعار إكمال المهارة: $e');
            }
          }
        } catch (e) {
          print('خطأ في معالجة المهارة ${skill.name}: $e');
        }
      }

      print('تم الانتهاء من التحقق من المهارات المكتملة');
    } catch (e) {
      // تسجيل الخطأ ولكن لا توقف العملية
      print('خطأ في التحقق من المهارات المكتملة: $e');
    }
  }

  // جلب المهارات المتاحة للاختيار (غير مكتملة)
  static Future<List<Skill>> getAvailableSkillsForUser(int userId) async {
    final db = await AppDatabase.database;

    try {
      // جلب جميع المهارات
      final allSkills = await getAllSkills();
      final availableSkills = <Skill>[];

      for (final skill in allSkills) {
        // جلب جميع التحديات لهذه المهارة
        final allSkillChallenges = await db.query(
          'Challenges',
          where: 'skill_id = ?',
          whereArgs: [skill.skillId],
        );

        // جلب التحديات المكتملة لهذه المهارة
        final completedSkillChallenges = await db.rawQuery(
          '''
          SELECT c.* FROM Challenges c
          INNER JOIN UserChallenges uc ON c.challenge_id = uc.challenge_id
          WHERE c.skill_id = ? AND uc.user_id = ?
        ''',
          [skill.skillId, userId],
        );

        // التحقق من أن المهارة لم تكتمل بعد
        if (allSkillChallenges.length == 0 ||
            completedSkillChallenges.length < allSkillChallenges.length) {
          availableSkills.add(skill);
        }
      }

      return availableSkills;
    } catch (e) {
      return [];
    }
  }
}
