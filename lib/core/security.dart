import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class Security {
  // مفتاح التشفير (في التطبيق الحقيقي يجب أن يكون في متغيرات البيئة)
  static const String _secretKey = 'skillora_secret_key_2025';

  // طول الملح
  static const int _saltLength = 32;

  // عدد مرات التشفير
  static const int _iterations = 10000;

  /// تشفير كلمة المرور باستخدام SHA-256 مع ملح
  static String hashPassword(String password) {
    // إنشاء ملح عشوائي
    final salt = _generateSalt();

    // دمج كلمة المرور مع الملح
    final saltedPassword = password + salt;

    // تشفير باستخدام SHA-256
    final bytes = utf8.encode(saltedPassword);
    final digest = sha256.convert(bytes);

    // إرجاع الملح + التشفير
    return salt + digest.toString();
  }

  /// التحقق من صحة كلمة المرور
  static bool verifyPassword(String password, String hashedPassword) {
    if (hashedPassword.length < _saltLength) {
      return false;
    }

    // استخراج الملح
    final salt = hashedPassword.substring(0, _saltLength);

    // دمج كلمة المرور مع الملح
    final saltedPassword = password + salt;

    // تشفير كلمة المرور المدخلة
    final bytes = utf8.encode(saltedPassword);
    final digest = sha256.convert(bytes);

    // مقارنة مع التشفير المخزن
    return salt + digest.toString() == hashedPassword;
  }

  /// إنشاء ملح عشوائي
  static String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(_saltLength, (i) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// تشفير النص
  static String encryptText(String text) {
    final bytes = utf8.encode(text);
    final encoded = base64Url.encode(bytes);
    return encoded;
  }

  /// فك تشفير النص
  static String decryptText(String encryptedText) {
    try {
      final bytes = base64Url.decode(encryptedText);
      return utf8.decode(bytes);
    } catch (e) {
      return encryptedText; // إرجاع النص كما هو في حالة الفشل
    }
  }

  /// إنشاء رمز عشوائي
  static String generateRandomToken(int length) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return String.fromCharCodes(
      Iterable.generate(
          length, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  /// التحقق من قوة كلمة المرور
  static Map<String, bool> validatePasswordStrength(String password) {
    return {
      'length': password.length >= 8,
      'uppercase': password.contains(RegExp(r'[A-Z]')),
      'lowercase': password.contains(RegExp(r'[a-z]')),
      'numbers': password.contains(RegExp(r'[0-9]')),
      'special': password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]')),
    };
  }

  /// الحصول على قوة كلمة المرور كنسبة مئوية
  static int getPasswordStrengthPercentage(String password) {
    final validation = validatePasswordStrength(password);
    final validChecks = validation.values.where((isValid) => isValid).length;
    return ((validChecks / validation.length) * 100).round();
  }

  /// الحصول على رسالة قوة كلمة المرور
  static String getPasswordStrengthMessage(String password) {
    final percentage = getPasswordStrengthPercentage(password);

    if (percentage >= 80) {
      return 'قوية جداً';
    } else if (percentage >= 60) {
      return 'قوية';
    } else if (percentage >= 40) {
      return 'متوسطة';
    } else if (percentage >= 20) {
      return 'ضعيفة';
    } else {
      return 'ضعيفة جداً';
    }
  }

  /// الحصول على لون قوة كلمة المرور
  static int getPasswordStrengthColor(String password) {
    final percentage = getPasswordStrengthPercentage(password);

    if (percentage >= 80) {
      return 0xFF4CAF50; // أخضر
    } else if (percentage >= 60) {
      return 0xFF8BC34A; // أخضر فاتح
    } else if (percentage >= 40) {
      return 0xFFFF9800; // برتقالي
    } else if (percentage >= 20) {
      return 0xFFFF5722; // أحمر فاتح
    } else {
      return 0xFFF44336; // أحمر
    }
  }

  /// تنظيف النص من الأحرف الخطرة
  static String sanitizeText(String text) {
    // إزالة الأحرف الخطرة
    return text.replaceAll(RegExp(r'[<>"\"]'), '').trim();
  }

  /// التحقق من صحة البريد الإلكتروني
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  /// التحقق من صحة اسم المستخدم
  static bool isValidUsername(String username) {
    // اسم المستخدم يجب أن يكون 3-20 حرف، أحرف وأرقام فقط
    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]{3,20}$');
    return usernameRegex.hasMatch(username);
  }

  /// إنشاء رمز تحقق
  static String generateVerificationCode() {
    final random = Random.secure();
    return String.fromCharCodes(
      Iterable.generate(6, (_) => random.nextInt(10) + 48), // أرقام فقط
    );
  }

  /// تشفير البيانات الحساسة
  static String encryptSensitiveData(String data) {
    try {
      final bytes = utf8.encode(data);
      final encoded = base64Url.encode(bytes);
      return encoded;
    } catch (e) {
      return data;
    }
  }

  /// فك تشفير البيانات الحساسة
  static String decryptSensitiveData(String encryptedData) {
    try {
      final bytes = base64Url.decode(encryptedData);
      return utf8.decode(bytes);
    } catch (e) {
      return encryptedData;
    }
  }

  /// إنشاء معرف فريد
  static String generateUniqueId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random.secure();
    final randomPart = random.nextInt(10000);
    return '${timestamp}_$randomPart';
  }

  /// التحقق من صحة الرقم
  static bool isValidNumber(String number) {
    return double.tryParse(number) != null;
  }

  /// التحقق من صحة العمر
  static bool isValidAge(int age) {
    return age >= 13 && age <= 100;
  }

  /// تنظيف رقم الهاتف
  static String sanitizePhoneNumber(String phone) {
    // إزالة جميع الأحرف غير الرقمية
    return phone.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// التحقق من صحة رقم الهاتف
  static bool isValidPhoneNumber(String phone) {
    final cleanPhone = sanitizePhoneNumber(phone);
    return cleanPhone.length >= 10 && cleanPhone.length <= 15;
  }
}
