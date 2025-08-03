import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FontLoader {
  static Future<void> loadFonts() async {
    try {
      // الخطوط معرفة في pubspec.yaml وسيتم تحميلها تلقائيًا
      debugPrint('تم تحميل الخطوط العربية بنجاح');
    } catch (e) {
      debugPrint('خطأ في تحميل الخطوط: $e');
      // في حالة فشل تحميل الخطوط، سيستخدم النظام الخط الافتراضي
    }
  }

  static String getFontFamily() {
    return 'Cairo';
  }

  static TextStyle getTextStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: getFontFamily(),
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle getHeadingStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return getTextStyle(
      fontSize: fontSize ?? 24,
      fontWeight: fontWeight ?? FontWeight.bold,
      color: color,
    );
  }

  static TextStyle getBodyStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return getTextStyle(
      fontSize: fontSize ?? 16,
      fontWeight: fontWeight ?? FontWeight.normal,
      color: color,
    );
  }

  static TextStyle getCaptionStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return getTextStyle(
      fontSize: fontSize ?? 14,
      fontWeight: fontWeight ?? FontWeight.normal,
      color: color,
    );
  }
}
