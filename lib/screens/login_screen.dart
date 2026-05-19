import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/screens/registration_screen.dart';
import 'package:maak/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passCtrl       = TextEditingController();

  bool _isLoading = false;
  bool _obscure   = true;
  bool _isEmail   = false;

  @override
  void initState() {
    super.initState();
    _identifierCtrl.addListener(() {
      final text = _identifierCtrl.text.trim();
      final isEmail = text.contains('@');
      if (isEmail != _isEmail) {
        setState(() => _isEmail = isEmail);
      }
    });
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  /// يحدد ما إذا كان المدخل بريداً أم رقم هاتف ويجهزه لـ Supabase
  String _getFinalIdentifier(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('@')) return trimmed;
    final clean = trimmed.replaceAll(RegExp(r'\s+'), '');
    return '$clean@maak.app';
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: _getFinalIdentifier(_identifierCtrl.text),
        password: _passCtrl.text,
      );

      // Fetch role immediately to determine navigation
      final userId = res.user?.id;
      if (userId != null) {
        final profile = await Supabase.instance.client
            .from('profiles')
            .select('user_role')
            .eq('id', userId)
            .single();
        
        final role = profile['user_role'] as String?;
        if (!mounted) return;

        if (role == 'admin') {
          Navigator.pushNamedAndRemoveUntil(context, '/admin_dashboard', (_) => false);
        } else if (role == 'driver') {
          Navigator.pushNamedAndRemoveUntil(context, '/driver_dashboard', (_) => false);
        } else {
          Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
        }
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 48),

                // Logo
                const Center(
                  child: CircleAvatar(
                    radius: 52,
                    backgroundColor: AppTheme.primaryColor,
                    child: Icon(Icons.directions_car_rounded,
                        size: 52, color: AppTheme.white),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'مرحباً بك في معك',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark),
                ),
                const SizedBox(height: 6),
                const Text(
                  'سجّل دخولك ببريدك الإلكتروني أو رقم الهاتف',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: AppTheme.textLight),
                ),
                const SizedBox(height: 40),

                // المعرف (إيميل أو هاتف)
                TextFormField(
                  controller: _identifierCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: _dec(
                    _isEmail ? 'البريد الإلكتروني' : 'رقم الهاتف',
                    _isEmail ? Icons.email_outlined : Icons.phone_android_rounded,
                    prefix: _isEmail ? null : _prefix(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'يرجى إدخال البيانات';
                    if (!_isEmail && v.trim().length < 9) return 'رقم الهاتف قصير جداً';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // كلمة المرور
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _signIn(),
                  decoration: _dec(
                    'كلمة المرور',
                    Icons.lock_outline_rounded,
                    suffix: IconButton(
                      icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                          color: AppTheme.textLight),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'كلمة المرور 6 أحرف على الأقل' : null,
                ),
                const SizedBox(height: 28),

                // زر الدخول
                ElevatedButton(
                  onPressed: _isLoading ? null : _signIn,
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                              color: AppTheme.white, strokeWidth: 2),
                        )
                      : const Text('تسجيل الدخول'),
                ),
                const SizedBox(height: 32),

                // رابط إنشاء حساب
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('ليس لديك حساب؟ ',
                        style: TextStyle(color: AppTheme.textLight)),
                    GestureDetector(
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RegistrationScreen())),
                      child: const Text(
                        'أنشئ حساباً',
                        style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'بالدخول أنت توافق على الشروط والأحكام',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppTheme.textLight),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _prefix() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: const Text('+249',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark)),
      );

  InputDecoration _dec(String label, IconData icon,
      {Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: prefix ?? Icon(icon, color: AppTheme.primaryColor),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppTheme.backgroundColor,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red)),
    );
  }
}
