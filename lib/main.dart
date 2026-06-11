import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:maak/features/delivery/presentation/widgets/connectivity_banner.dart';
import 'package:maak/services/notification_service.dart';
import 'package:maak/core/constants.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/services/auth_service.dart';
import 'package:maak/core/database/local_database.dart';
import 'package:maak/features/delivery/data/repositories/sync_worker.dart';
import 'package:maak/features/delivery/data/repositories/delivery_providers.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:maak/core/providers/theme_provider.dart';
import 'package:maak/screens/profile/wallet_screen.dart';
import 'package:maak/screens/login_screen.dart';
import 'package:maak/screens/dashboards/admin_dashboard.dart';
import 'package:maak/screens/dashboards/client_dashboard.dart';
import 'package:maak/screens/dashboards/driver_dashboard.dart';
import 'package:maak/screens/dashboards/admin/topup_requests_screen.dart';
import 'package:maak/screens/otp_screen.dart';
import 'package:maak/screens/auth/driver_onboarding_screen.dart';
import 'package:maak/screens/splash_screen.dart';
import 'package:maak/utils/driver_routing.dart';

// ─────────────────────────────────────────────────────────────────────────────
// 🚧 DEV MODE — اضبط هذا المتغير
//    true  → تجاوز تسجيل الدخول، ادخل مباشرة للـ Dashboard
//    false → التدفق الطبيعي (Login → Auth → Dashboard)
// ─────────────────────────────────────────────────────────────────────────────
const bool kDevMode = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables for secure API key management
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('⚠️ Failed to load .env file: $e');
  }

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('⚠️ Firebase init failed: $e');
  }

  try {
    await Supabase.initialize(
      url: AppConstants.supabaseUrl,
      anonKey: AppConstants.supabaseAnonKey,
    );
  } catch (e) {
    debugPrint('⚠️ Supabase init failed: $e');
  }

  // Initialize Local Database (Isar)
  try {
    await LocalDatabase().initialize();
  } catch (e) {
    debugPrint('⚠️ LocalDatabase init failed: $e');
  }

  // Initialize Notification Service
  try {
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('⚠️ NotificationService init failed: $e');
  }

  // Start SyncWorker
  try {
    final container = ProviderContainer();
    final syncWorker = SyncWorker(
      container.read(deliveryRepositoryProvider),
      container.read(tripRepositoryProvider),
      container.read(bookingRepositoryProvider),
      container.read(transactionRepositoryProvider),
      container.read(chatRepositoryProvider),
      Connectivity(),
    );
    syncWorker.start();
  } catch (e) {
    debugPrint('⚠️ SyncWorker init failed: $e');
  }

  debugPrint(kDevMode
      ? '🚧 DEV MODE: Auth bypassed — logged in as Omer Dev'
      : '✅ Supabase initialized: ${AppConstants.supabaseUrl}');

  runApp(const ProviderScope(child: MaakApp()));
}

class MaakApp extends ConsumerWidget {
  const MaakApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: kDevMode, // banner يذكّرك إن DEV MODE شغّال
      themeMode: themeMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar', 'AE')],
      locale: const Locale('ar', 'AE'),
      home: const SplashScreen(), // PROD: SplashScreen is the initial route; kDevMode uses named route '/dashboard' directly
      routes: {
        '/login':           (_) => const LoginScreen(),
        '/dashboard':       (_) => const ClientDashboard(),
        '/wallet':          (_) => const WalletScreen(),
        '/admin_dashboard': (_) => const AdminDashboard(),
        '/driver_dashboard': (_) => const DriverDashboard(),
        '/admin_topup_requests': (_) => const AdminTopupRequestsScreen(),
        '/otp': (_) => const OtpScreen(),
        '/driver_onboarding': (_) => const DriverOnboardingScreen(),
      },
    );
  }
}

// ─── Auth Gate (PROD only) ────────────────────────────────────────────────────

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => AuthGateState();
}

class AuthGateState extends State<AuthGate> {
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _authService.authStateChanges.listen((data) async {
      if (!mounted) return;
      final event = data.event;
      
      if (event == AuthChangeEvent.signedIn || event == AuthChangeEvent.tokenRefreshed) {
        final profile = await _authService.getCurrentUserProfile();
        if (!mounted) return;

        if (profile?.userRole == 'admin') {
          Navigator.pushNamedAndRemoveUntil(context, '/admin_dashboard', (_) => false);
        } else if (profile?.userRole == 'driver') {
          navigateDriver(context, profile?.id ?? '');
        } else {
          Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
        }
      } else if (event == AuthChangeEvent.signedOut) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_authService.isLoggedIn) return const LoginScreen();
    
    return FutureBuilder(
      future: _authService.getCurrentUserProfile(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final profile = snapshot.data;
        if (profile?.userRole == 'admin') {
          return const AdminDashboard();
        } else if (profile?.userRole == 'driver') {
          return const DriverDashboard();
        }
        return const ClientDashboard();
      },
    );
  }
}
  