// استخدم هذا الملف كمرجع للتبديل بين شاشات الاختبار والتطبيق الرئيسي

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/config/supabase_config.dart';
import 'package:maak/services/firebase_options.dart';
import 'package:maak/services/firebase_service.dart';
import 'package:maak/services/supabase_service.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/screens/login_screen.dart';
import 'package:maak/screens/main_dashboard.dart';
import 'package:maak/screens/supabase_test_screen.dart';

/// ==========================================
/// CONFIGURATION OPTIONS / خيارات الإعدادات
/// ==========================================

// اختر واحد من الخيارات التالية:

// 1. إذا أردت إظهار شاشة اختبار Supabase عند البدء
const bool SHOW_TEST_SCREEN = true;

// 2. إذا أردت الرجوع للشاشة الرئيسية (بعد الانتهاء من الاختبار)
const bool SHOW_MAIN_APP = false;

/// ==========================================
/// INITIALIZATION CODE / كود التهيئة
/// ==========================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Supabase
  await Supabase.initialize(
    url: SupabaseConfig.supabaseUrl,
    anonKey: SupabaseConfig.supabaseAnonKey,
  );

  // Initialize Services
  FirebaseService();
  SupabaseService();

  runApp(const ProviderScope(child: MaakApp()));
}

class MaakApp extends StatelessWidget {
  const MaakApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Get current auth session
    final session = Supabase.instance.client.auth.currentSession;

    // Select home screen based on configuration
    Widget homeScreen;

    if (SHOW_TEST_SCREEN) {
      // Show Supabase Test Screen
      homeScreen = const SupabaseTestScreen();
    } else if (SHOW_MAIN_APP) {
      // Show Main App
      homeScreen = session != null ? const MainDashboard() : const LoginScreen();
    } else {
      // Show Login Screen by default
      homeScreen = const LoginScreen();
    }

    return MaterialApp(
      title: 'معك - Maak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar', 'AE')],
      locale: const Locale('ar', 'AE'),
      home: homeScreen,
    );
  }
}

/// ==========================================
/// INSTRUCTIONS / التعليمات
/// ==========================================
/// 
/// لتبديل الشاشات، قم بتغيير قيمة الثوابت أعلاه:
/// 
/// 1. لاختبار Supabase:
///    - SHOW_TEST_SCREEN = true
///    - SHOW_MAIN_APP = false
/// 
/// 2. لتشغيل التطبيق الرئيسي:
///    - SHOW_TEST_SCREEN = false
///    - SHOW_MAIN_APP = true
/// 
/// 3. لعرض شاشة تسجيل الدخول:
///    - SHOW_TEST_SCREEN = false
///    - SHOW_MAIN_APP = false
