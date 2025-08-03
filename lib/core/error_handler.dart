import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ErrorHandler {
  // أنواع الأخطاء المختلفة
  static const String databaseError = 'خطأ في قاعدة البيانات';
  static const String networkError = 'خطأ في الاتصال';
  static const String validationError = 'خطأ في التحقق من البيانات';
  static const String authError = 'خطأ في المصادقة';
  static const String generalError = 'حدث خطأ غير متوقع';

  // معالجة الأخطاء العامة
  static void handleError(BuildContext context, dynamic error,
      {String? customMessage}) {
    String message = customMessage ?? _getErrorMessage(error);

    // عرض رسالة الخطأ للمستخدم
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );

    // تسجيل الخطأ للتطوير
    _logError(error, message);
  }

  // معالجة أخطاء قاعدة البيانات
  static void handleDatabaseError(BuildContext context, dynamic error) {
    String message = databaseError;

    if (error.toString().contains('UNIQUE constraint failed')) {
      message = 'هذا العنصر موجود مسبقاً';
    } else if (error.toString().contains('FOREIGN KEY constraint failed')) {
      message = 'لا يمكن حذف هذا العنصر لارتباطه بعناصر أخرى';
    } else if (error.toString().contains('NOT NULL constraint failed')) {
      message = 'يرجى ملء جميع الحقول المطلوبة';
    }

    handleError(context, error, customMessage: message);
  }

  // معالجة أخطاء المصادقة
  static void handleAuthError(BuildContext context, dynamic error) {
    String message = authError;

    if (error.toString().contains('Invalid credentials')) {
      message = 'البريد الإلكتروني أو كلمة المرور غير صحيحة';
    } else if (error.toString().contains('User not found')) {
      message = 'المستخدم غير موجود';
    } else if (error.toString().contains('Email already exists')) {
      message = 'البريد الإلكتروني مستخدم مسبقاً';
    }

    handleError(context, error, customMessage: message);
  }

  // معالجة أخطاء التحقق من البيانات
  static void handleValidationError(
      BuildContext context, String field, String error) {
    String message = 'خطأ في حقل $field: $error';
    handleError(context, error, customMessage: message);
  }

  // عرض رسالة نجاح
  static void showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  // عرض رسالة تحذير
  static void showWarning(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  // عرض رسالة معلومات
  static void showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  // عرض مربع حوار للتأكيد
  static Future<bool> showConfirmationDialog(
    BuildContext context,
    String title,
    String message, {
    String confirmText = 'تأكيد',
    String cancelText = 'إلغاء',
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              title,
              style: const TextStyle(
                  fontFamily: 'Cairo', fontWeight: FontWeight.bold),
            ),
            content: Text(
              message,
              style: const TextStyle(fontFamily: 'Cairo'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  cancelText,
                  style: const TextStyle(fontFamily: 'Cairo'),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  confirmText,
                  style: const TextStyle(fontFamily: 'Cairo'),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  // الحصول على رسالة الخطأ المناسبة
  static String _getErrorMessage(dynamic error) {
    if (error.toString().contains('database')) {
      return databaseError;
    } else if (error.toString().contains('network') ||
        error.toString().contains('connection')) {
      return networkError;
    } else if (error.toString().contains('validation') ||
        error.toString().contains('invalid')) {
      return validationError;
    } else if (error.toString().contains('auth') ||
        error.toString().contains('login')) {
      return authError;
    } else {
      return generalError;
    }
  }

  // تسجيل الأخطاء للتطوير
  static void _logError(dynamic error, String message) {
    // في التطبيق الحقيقي، يمكن إرسال الأخطاء لخدمة مراقبة الأخطاء
    debugPrint('Error: $error');
    debugPrint('Message: $message');
    debugPrint('Stack trace: ${StackTrace.current}');
  }

  // معالجة الأخطاء غير المتوقعة
  static void handleUnexpectedError(
      BuildContext context, dynamic error, StackTrace? stackTrace) {
    String message = 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';

    // في وضع التطوير، عرض تفاصيل الخطأ
    if (const bool.fromEnvironment('dart.vm.product') == false) {
      message += '\n\nالتفاصيل: $error';
    }

    handleError(context, error, customMessage: message);

    // تسجيل الخطأ مع Stack Trace
    debugPrint('Unexpected Error: $error');
    if (stackTrace != null) {
      debugPrint('Stack Trace: $stackTrace');
    }
  }

  // التحقق من صحة المدخلات
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) {
      return 'البريد الإلكتروني مطلوب';
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) {
      return 'البريد الإلكتروني غير صحيح';
    }

    return null;
  }

  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'كلمة المرور مطلوبة';
    }

    if (password.length < 6) {
      return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
    }

    return null;
  }

  static String? validateUsername(String? username) {
    if (username == null || username.isEmpty) {
      return 'اسم المستخدم مطلوب';
    }

    if (username.length < 3) {
      return 'اسم المستخدم يجب أن يكون 3 أحرف على الأقل';
    }

    return null;
  }

  static String? validateAge(String? age) {
    if (age == null || age.isEmpty) {
      return 'العمر مطلوب';
    }

    final ageNum = int.tryParse(age);
    if (ageNum == null) {
      return 'العمر يجب أن يكون رقماً';
    }

    if (ageNum < 13 || ageNum > 100) {
      return 'العمر يجب أن يكون بين 13 و 100';
    }

    return null;
  }
}
