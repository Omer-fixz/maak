import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';

class ConnectionTestScreen extends StatefulWidget {
  const ConnectionTestScreen({super.key});

  @override
  State<ConnectionTestScreen> createState() => _ConnectionTestScreenState();
}

class _ConnectionTestScreenState extends State<ConnectionTestScreen> {
  String _status = 'اضغط الزر لاختبار الاتصال';
  bool _isLoading = false;
  bool? _isConnected;

  Future<void> _testConnection() async {
    setState(() {
      _isLoading = true;
      _status = 'جاري الاتصال بـ Supabase...';
      _isConnected = null;
    });

    try {
      // نحاول نجيب أي بيانات من Supabase — حتى لو الجدول فاضي يرجع []
      await Supabase.instance.client
          .from('users')
          .select('id')
          .limit(1);

      setState(() {
        _isConnected = true;
        _status = '✅ الاتصال ناجح!\nتم الاتصال بـ Supabase بنجاح.\nProject: okbfpyfmdldbsmxjegdy';
      });
    } on PostgrestException catch (e) {
      // حتى لو الجدول مش موجود، الاتصال شغال
      if (e.code == '42P01') {
        setState(() {
          _isConnected = true;
          _status = '✅ الاتصال ناجح!\nالسيرفر يعمل — جدول users غير موجود بعد.\nProject: okbfpyfmdldbsmxjegdy';
        });
      } else {
        setState(() {
          _isConnected = false;
          _status = '❌ خطأ من Supabase:\n${e.message}';
        });
      }
    } catch (e) {
      setState(() {
        _isConnected = false;
        _status = '❌ فشل الاتصال:\n${e.toString()}';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo
              const CircleAvatar(
                radius: 56,
                backgroundColor: AppTheme.primaryColor,
                child: Icon(Icons.directions_car_rounded, size: 56, color: AppTheme.white),
              ),
              const SizedBox(height: 24),
              const Text(
                'معك جاهز',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.textDark),
              ),
              const SizedBox(height: 8),
              const Text(
                'Maak App is Ready',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppTheme.textLight, letterSpacing: 1),
              ),
              const SizedBox(height: 48),

              // Status Card
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _isConnected == null
                      ? AppTheme.white
                      : _isConnected!
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isConnected == null
                        ? Colors.grey.shade200
                        : _isConnected!
                            ? Colors.green.shade200
                            : Colors.red.shade200,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    if (_isLoading)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
                      )
                    else
                      Icon(
                        _isConnected == null
                            ? Icons.cloud_outlined
                            : _isConnected!
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_off_rounded,
                        color: _isConnected == null
                            ? AppTheme.textLight
                            : _isConnected!
                                ? Colors.green
                                : Colors.red,
                        size: 28,
                      ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _status,
                        style: TextStyle(
                          fontSize: 14,
                          color: _isConnected == null
                              ? AppTheme.textLight
                              : _isConnected!
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Test Button
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _testConnection,
                icon: const Icon(Icons.wifi_tethering_rounded),
                label: const Text('اختبار الاتصال بـ Supabase'),
              ),

              const SizedBox(height: 12),

              // Go to App Button
              OutlinedButton(
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/login');
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.primaryColor),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('الذهاب للتطبيق', style: TextStyle(color: AppTheme.primaryColor, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
