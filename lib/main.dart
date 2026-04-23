import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/constants.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/screens/login_screen.dart';
import 'package:maak/screens/main_dashboard.dart';
import 'package:maak/widgets/maak_map.dart' show initMapTileCache;

// ─────────────────────────────────────────────────────────────────────────────
// 🚧 DEV MODE — اضبط هذا المتغير
//    true  → تجاوز تسجيل الدخول، ادخل مباشرة للـ Dashboard
//    false → التدفق الطبيعي (Login → Auth → Dashboard)
// ─────────────────────────────────────────────────────────────────────────────
const bool kDevMode = true;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  // تهيئة cache الخرائط — يخزن الـ tiles محلياً للأداء
  await initMapTileCache();

  debugPrint(kDevMode
      ? '🚧 DEV MODE: Auth bypassed — logged in as Omer Dev'
      : '✅ Supabase initialized: ${AppConstants.supabaseUrl}');

  runApp(const ProviderScope(child: MaakApp()));
}

class MaakApp extends StatelessWidget {
  const MaakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: kDevMode, // banner يذكّرك إن DEV MODE شغّال
      theme: AppTheme.lightTheme,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar', 'AE')],
      locale: const Locale('ar', 'AE'),
      home: kDevMode
          ? const MainDashboard() // 🚧 DEV: مباشرة للـ Dashboard
          : const _AuthGate(),   // ✅ PROD: التدفق الطبيعي
      routes: {
        '/login':     (_) => const LoginScreen(),
        '/dashboard': (_) => const MainDashboard(),
      },
    );
  }
}

// ─── Auth Gate (PROD only) ────────────────────────────────────────────────────
// هذا الكلاس لا يُستخدم في DEV MODE — محفوظ للـ production

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  @override
  void initState() {
    super.initState();
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (!mounted) return;
      final event = data.event;
      if (event == AuthChangeEvent.signedIn ||
          event == AuthChangeEvent.tokenRefreshed) {
        Navigator.pushNamedAndRemoveUntil(
            context, '/dashboard', (_) => false);
      } else if (event == AuthChangeEvent.signedOut) {
        Navigator.pushNamedAndRemoveUntil(
            context, '/login', (_) => false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasSession =
        Supabase.instance.client.auth.currentSession != null;
    return hasSession ? const MainDashboard() : const LoginScreen();
  }
}
