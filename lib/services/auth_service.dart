import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/user.dart';

class AuthService {
  // تسجيل مستخدم جديد
  static Future<User?> registerUser({
    required String username,
    required String email,
    required String password,
    int? age,
    String? gender,
  }) async {
    final db = await AppDatabase.database;
    try {
      // التحقق من عدم وجود البريد الإلكتروني مسبقاً
      final existingUser = await db.query(
        'Users',
        where: 'email = ?',
        whereArgs: [email],
      );

      if (existingUser.isNotEmpty) {
        // البريد الإلكتروني مستخدم مسبقاً
        return null;
      }

      // التحقق من عدم وجود اسم المستخدم مسبقاً
      final existingUsername = await db.query(
        'Users',
        where: 'username = ?',
        whereArgs: [username],
      );

      if (existingUsername.isNotEmpty) {
        // اسم المستخدم مستخدم مسبقاً
        return null;
      }

      int userId = await db.insert('Users', {
        'username': username,
        'email': email,
        'password': password, // في التطبيق الحقيقي: استخدم تشفير!
        'age': age,
        'gender': gender,
        'total_points': 0,
      });
      return User(
        userId: userId,
        username: username,
        email: email,
        password: password,
        age: age,
        gender: gender,
        totalPoints: 0,
      );
    } catch (e) {
      // إذا كان هناك خطأ (مثل تكرار البريد الإلكتروني أو اسم المستخدم)
      return null;
    }
  }

  // تسجيل الدخول للمستخدمين العاديين
  static Future<User?> loginUser({
    required String email,
    required String password,
  }) async {
    final db = await AppDatabase.database;

    // التحقق من أن المستخدم ليس أدمن
    final adminCheck = await db.query(
      'Admins',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (adminCheck.isNotEmpty) {
      // المستخدم أدمن، لا يمكنه تسجيل الدخول كـ مستخدم عادي
      return null;
    }

    // البحث في جدول المستخدمين العاديين
    final result = await db.query(
      'Users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );

    if (result.isNotEmpty) {
      return User.fromMap(result.first);
    }
    return null;
  }

  // تسجيل دخول الأدمن
  static Future<Map<String, dynamic>?> loginAdmin({
    required String email,
    required String password,
  }) async {
    final db = await AppDatabase.database;
    try {
      print('البحث عن الأدمن: $email');

      final result = await db.query(
        'Admins',
        where: 'email = ? AND password = ?',
        whereArgs: [email, password],
      );

      print('عدد نتائج البحث عن الأدمن: ${result.length}');

      if (result.isNotEmpty) {
        final adminData = {
          'admin_id': result.first['admin_id'],
          'user_id': result.first['user_id'],
          'username': result.first['username'],
          'email': result.first['email'],
          'is_admin': true,
        };
        print('تم العثور على الأدمن: ${adminData['username']}');
        return adminData;
      } else {
        print('لم يتم العثور على الأدمن');
        return null;
      }
    } catch (e) {
      print('خطأ في تسجيل دخول الأدمن: $e');
      return null;
    }
  }

  // إنشاء حساب أدمن افتراضي
  static Future<void> createDefaultAdmin() async {
    final db = await AppDatabase.database;

    // التحقق من وجود أدمن افتراضي
    final existingAdmin = await db.query(
      'Admins',
      where: 'email = ?',
      whereArgs: ['ruba.admin@skillora.com'],
    );

    if (existingAdmin.isEmpty) {
      // إنشاء 3 حسابات إدارية
      final admins = [
        {
          'username': 'ربى الأدمن',
          'email': 'ruba.admin@skillora.com',
          'password': 'admin123',
        },
        {
          'username': 'اسماء الأدمن',
          'email': 'asmaa.admin@skillora.com',
          'password': 'admin123',
        },
        {
          'username': 'رنا الأدمن',
          'email': 'rana.admin@skillora.com',
          'password': 'admin123',
        },
      ];

      for (var admin in admins) {
        // إنشاء مستخدم عادي أولاً
        int userId = await db.insert('Users', {
          'username': admin['username'],
          'email': admin['email'],
          'password': admin['password'],
          'age': 30,
          'gender': 'أنثى',
          'total_points': 0,
        });

        // إنشاء حساب الأدمن
        await db.insert('Admins', {
          'user_id': userId,
          'username': admin['username'],
          'email': admin['email'],
          'password': admin['password'],
        });
      }

      print('تم إنشاء الحسابات الإدارية بنجاح');
    }
  }

  // جلب مستخدم بالبريد الإلكتروني
  static Future<User?> getUserByEmail(String email) async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Users',
      where: 'email = ?',
      whereArgs: [email],
    );
    if (result.isNotEmpty) {
      return User.fromMap(result.first);
    }
    return null;
  }

  // جلب معلومات الأدمن الافتراضي
  static Future<Map<String, dynamic>?> getDefaultAdminInfo() async {
    final db = await AppDatabase.database;
    final result = await db.query(
      'Admins',
      where: 'email = ?',
      whereArgs: ['ruba.admin@skillora.com'],
    );
    if (result.isNotEmpty) {
      return {
        'admin_id': result.first['admin_id'],
        'user_id': result.first['user_id'],
        'username': result.first['username'],
        'email': result.first['email'],
      };
    }
    return null;
  }

  // إنشاء البيانات الأساسية (الأداريين والمهارات والتحديات)
  static Future<void> createSampleData() async {
    final db = await AppDatabase.database;

    try {
      // إنشاء 3 حسابات إدارية (إذا لم تكن موجودة)
      final existingAdmins = await db.query('Admins');
      if (existingAdmins.isEmpty) {
        final admins = [
          {
            'username': 'ربى الأدمن',
            'email': 'ruba.admin@skillora.com',
            'password': 'admin123',
          },
          {
            'username': 'اسماء الأدمن',
            'email': 'asmaa.admin@skillora.com',
            'password': 'admin123',
          },
          {
            'username': 'رنا الأدمن',
            'email': 'rana.admin@skillora.com',
            'password': 'admin123',
          },
        ];

        for (var admin in admins) {
          // إنشاء مستخدم عادي أولاً
          int userId = await db.insert('Users', {
            'username': admin['username'],
            'email': admin['email'],
            'password': admin['password'],
            'age': 30,
            'gender': 'أنثى',
            'total_points': 0,
          });

          // إنشاء حساب الأدمن
          await db.insert('Admins', {
            'user_id': userId,
            'username': admin['username'],
            'email': admin['email'],
            'password': admin['password'],
          });
        }
      }

      // إنشاء المهارات والتحديات (دائماً)
      final existingSkills = await db.query('Skills');
      if (existingSkills.isEmpty) {
        // إنشاء 5 مهارات وحفظ معرفاتها
        final skills = [
          {
            'name': 'التواصل الفعال',
            'description': 'مهارات التواصل والتفاعل مع الآخرين بفعالية',
          },
          {
            'name': 'القيادة والإدارة',
            'description': 'مهارات القيادة وإدارة الفرق والمشاريع',
          },
          {
            'name': 'إدارة الوقت',
            'description': 'مهارات تنظيم الوقت وترتيب الأولويات',
          },
          {
            'name': 'حل المشكلات',
            'description': 'مهارات التحليل وحل المشكلات بطريقة إبداعية',
          },
          {
            'name': 'العمل الجماعي',
            'description': 'مهارات العمل ضمن فريق والتعاون مع الآخرين',
          },
        ];

        // حفظ المهارات وجمع معرفاتها
        final skillIds = <int>[];
        for (var skill in skills) {
          final skillId = await db.insert('Skills', skill);
          skillIds.add(skillId);
        }

        // إنشاء 25 تحدي (5 لكل مهارة)
        final challenges = [
          // مهارة التواصل الفعال
          {
            'skill_id': skillIds[0],
            'title': 'تحدي المحادثة اليومية',
            'description': 'تواصل مع شخص جديد كل يوم لمدة أسبوع',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[0],
            'title': 'تحدي العرض التقديمي',
            'description': 'قدم عرضاً تقديمياً لمجموعة من الناس',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[0],
            'title': 'تحدي الاستماع النشط',
            'description': 'مارس الاستماع النشط في 3 محادثات مختلفة',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[0],
            'title': 'تحدي التعبير عن الرأي',
            'description': 'عبّر عن رأيك بوضوح في 5 مواقف مختلفة',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[0],
            'title': 'تحدي حل النزاعات بالحوار',
            'description': 'حل نزاعاً بالحوار والتفاهم مع شخص آخر',
            'date': DateTime.now().toIso8601String(),
          },
          // مهارة القيادة والإدارة
          {
            'skill_id': skillIds[1],
            'title': 'تحدي قيادة المشروع',
            'description': 'قود مشروع صغير لمدة أسبوع',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[1],
            'title': 'تحدي حل النزاعات',
            'description': 'ساعد في حل نزاع بين فريقين',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[1],
            'title': 'تحدي اتخاذ القرارات',
            'description': 'اتخذ 3 قرارات مهمة في يوم واحد',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[1],
            'title': 'تحدي تحفيز الفريق',
            'description': 'حفز فريقك على تحقيق هدف صعب',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[1],
            'title': 'تحدي التخطيط الاستراتيجي',
            'description': 'ضع خطة استراتيجية لمشروع لمدة شهر',
            'date': DateTime.now().toIso8601String(),
          },
          // مهارة إدارة الوقت
          {
            'skill_id': skillIds[2],
            'title': 'تحدي الجدول الزمني',
            'description': 'أنشئ جدولاً زمنياً لمدة أسبوع والتزم به',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[2],
            'title': 'تحدي الأولويات',
            'description': 'رتب مهامك حسب الأولوية لمدة 3 أيام',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[2],
            'title': 'تحدي التركيز',
            'description': 'ركز على مهمة واحدة لمدة ساعتين متواصلتين',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[2],
            'title': 'تحدي تجنب التسويف',
            'description': 'أنجز مهمة صعبة في نفس اليوم دون تأجيل',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[2],
            'title': 'تحدي التوازن',
            'description': 'وازن بين العمل والحياة الشخصية لمدة أسبوع',
            'date': DateTime.now().toIso8601String(),
          },
          // مهارة حل المشكلات
          {
            'skill_id': skillIds[3],
            'title': 'تحدي التفكير الإبداعي',
            'description': 'حل مشكلة بطريقة إبداعية غير تقليدية',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[3],
            'title': 'تحدي التحليل المنطقي',
            'description': 'حلل مشكلة معقدة وقدم حلولاً متعددة',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[3],
            'title': 'تحدي التفكير النقدي',
            'description': 'حلل 3 مواقف مختلفة بطريقة نقدية',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[3],
            'title': 'تحدي البحث عن الحلول',
            'description': 'ابحث عن حلول لمشكلة من 5 مصادر مختلفة',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[3],
            'title': 'تحدي تطبيق الحلول',
            'description': 'طبق حلولك على مشكلة حقيقية',
            'date': DateTime.now().toIso8601String(),
          },
          // مهارة العمل الجماعي
          {
            'skill_id': skillIds[4],
            'title': 'تحدي التعاون',
            'description': 'شارك في مشروع جماعي لمدة أسبوع',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[4],
            'title': 'تحدي دعم الفريق',
            'description': 'ساعد عضو في فريقك في مهمة صعبة',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[4],
            'title': 'تحدي المشاركة',
            'description': 'شارك معرفتك مع 3 أشخاص مختلفين',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[4],
            'title': 'تحدي بناء العلاقات',
            'description': 'ابن علاقة عمل قوية مع شخص جديد',
            'date': DateTime.now().toIso8601String(),
          },
          {
            'skill_id': skillIds[4],
            'title': 'تحدي حل المشاكل الجماعية',
            'description': 'شارك في حل مشكلة تؤثر على الفريق',
            'date': DateTime.now().toIso8601String(),
          },
        ];

        for (var challenge in challenges) {
          await db.insert('Challenges', challenge);
        }
      }
    } catch (e) {
      print('خطأ في إنشاء البيانات الأساسية: $e');
    }
  }

  // تسجيل مستخدم جديد مع رسائل خطأ مفصلة
  static Future<Map<String, dynamic>> registerUserWithDetails({
    required String username,
    required String email,
    required String password,
    int? age,
    String? gender,
  }) async {
    final db = await AppDatabase.database;
    try {
      // التحقق من عدم وجود البريد الإلكتروني مسبقاً
      final existingUser = await db.query(
        'Users',
        where: 'email = ?',
        whereArgs: [email],
      );

      if (existingUser.isNotEmpty) {
        return {'success': false, 'error': 'البريد الإلكتروني مستخدم مسبقاً'};
      }

      // التحقق من عدم وجود اسم المستخدم مسبقاً
      final existingUsername = await db.query(
        'Users',
        where: 'username = ?',
        whereArgs: [username],
      );

      if (existingUsername.isNotEmpty) {
        return {'success': false, 'error': 'اسم المستخدم مستخدم مسبقاً'};
      }

      int userId = await db.insert('Users', {
        'username': username,
        'email': email,
        'password': password,
        'age': age,
        'gender': gender,
        'total_points': 0,
      });

      return {
        'success': true,
        'user': User(
          userId: userId,
          username: username,
          email: email,
          password: password,
          age: age,
          gender: gender,
          totalPoints: 0,
        )
      };
    } catch (e) {
      return {'success': false, 'error': 'حدث خطأ أثناء إنشاء الحساب'};
    }
  }
}
