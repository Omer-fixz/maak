import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/services/auth_service.dart';
import 'package:maak/screens/login_screen.dart';
import 'package:maak/screens/dashboards/admin_dashboard.dart';
import 'package:maak/screens/dashboards/client_dashboard.dart';
import 'package:maak/screens/dashboards/driver_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // محاكاة وقت تحميل بسيط
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final session = Supabase.instance.client.auth.currentSession;

    if (session == null) {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
      return;
    }

    try {
      final profile = await _authService.getCurrentUserProfile();
      if (!mounted) return;

      if (profile?.userRole == 'admin') {
        Navigator.pushReplacementNamed(context, '/admin_dashboard');
      } else if (profile?.userRole == 'driver') {
        Navigator.pushReplacementNamed(context, '/driver_dashboard');
      } else {
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } catch (e) {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // يمكن استبداله بشعار التطبيق لاحقاً
            Icon(Icons.directions_car, size: 100, color: Colors.blue),
            S зазо(height: 20),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
