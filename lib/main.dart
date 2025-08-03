import 'package:flutter/material.dart';
import 'screens/splash/splash_screen.dart';
import 'core/app_theme.dart';
import 'services/auth_service.dart';

void main() async {
  // تأكد من تهيئة Flutter
  WidgetsFlutterBinding.ensureInitialized();

  // إنشاء حساب الأدمن الافتراضي
  await AuthService.createDefaultAdmin();

  // إنشاء البيانات الأساسية (الأداريين والمهارات والتحديات)
  await AuthService.createSampleData();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Skillora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
