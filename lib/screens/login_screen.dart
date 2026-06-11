import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/screens/registration_screen.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/utils/driver_routing.dart';

/// ── شاشة الدخول — بنمط BlaBlaCar ──────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isLoading = false;
  bool _obscure = true;
  bool _isEmail = false;
  bool _showLoginForm = false; // true = عرض فورم الدخول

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
      final identifier = _getFinalIdentifier(_identifierCtrl.text);
      
      // We always use signInWithPassword because phone numbers are mapped to @maak.app
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: identifier,
        password: _passCtrl.text,
      );
      
      if (res.user != null && mounted) {
        final profile = await Supabase.instance.client
            .from('profiles')
            .select('user_role')
            .eq('id', res.user!.id)
            .maybeSingle();
        final role = profile?['user_role'] as String?;
        _navigateByRole(role ?? 'passenger', res.user!.id);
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

  void _navigateByRole(String role, String userId) {
    if (role == 'admin') {
      Navigator.pushNamedAndRemoveUntil(context, '/admin_dashboard', (_) => false);
    } else if (role == 'driver') {
      navigateDriver(context, userId);
    } else {
      Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _showLoginForm ? _buildLoginForm() : _buildOptionsView(),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ── Options View (BlaBlaCar login style) ──────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildOptionsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 56),

        // Logo
        const MashiLogo(size: 48),
        const SizedBox(height: 40),

        // عنوان
        Text(
          'كيــف عايز تـدّخُل؟',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'اختار الطريقة المناسبة ليك',
          style: TextStyle(
            fontSize: 15,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 40),

        // ── خيارات الدخول (ListTile style — زي BlaBlaCar) ────────────
        _LoginOptionTile(
          icon: Icons.phone_android_rounded,
          title: 'كمّل برقم التلفون',
          onTap: () => setState(() {
            _showLoginForm = true;
            _isEmail = false;
            _identifierCtrl.clear();
          }),
        ),
        const Divider(height: 1, indent: 56),

        _LoginOptionTile(
          icon: Icons.email_outlined,
          title: 'كمّل بالإيميل',
          onTap: () => setState(() {
            _showLoginForm = true;
            _isEmail = true;
            _identifierCtrl.clear();
          }),
        ),
        const Divider(height: 1, indent: 56),

        const SizedBox(height: 48),

        // ── رابط التسجيل ────────────────────────────────────────────
        Center(
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegistrationScreen()),
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'ما عندك حساب؟ ',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 15),
                  ),
                  TextSpan(
                    text: 'أضغــط هنا و سجّــل معانا🫵',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      decorationColor: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 40),

        // ── شروط ────────────────────────────────────────────────────
        Center(
          child: Text(
            'بالدخول أنت موافق على الشروط والأحكام',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ── Login Form (email/phone + password) ───────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildLoginForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          // Back button
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => setState(() => _showLoginForm = false),
            ),
          ),
          const SizedBox(height: 16),

          // Logo
          const MashiLogo(size: 40),
          const SizedBox(height: 24),

          Text(
            _isEmail ? 'ادخل بالإيميل' : 'ادخل برقم التلفون',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 32),

          // المعرف (إيميل أو هاتف)
          TextFormField(
            controller: _identifierCtrl,
            keyboardType: _isEmail ? TextInputType.emailAddress : TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: _isEmail ? 'الإيميل' : 'رقم التلفون',
              prefixIcon: _isEmail
                  ? Icon(Icons.email_outlined, color: Theme.of(context).colorScheme.primary)
                  : null,
              prefix: _isEmail ? null : _prefix(),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'يرجى إدخال البيانات';
              if (!_isEmail && v.trim().length < 9) return 'رقم التلفون قصير جداً';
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
            decoration: InputDecoration(
              labelText: 'كلمة المرور',
              prefixIcon: Icon(Icons.lock_outline_rounded, color: Theme.of(context).colorScheme.primary),
              suffixIcon: IconButton(
                icon: Icon(
                    _obscure ? Icons.visibility_off : Icons.visibility,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) =>
                (v == null || v.length < 6) ? 'كلمة المرور 6 أحرف على الأقل' : null,
          ),
          const SizedBox(height: 28),

          // زر الدخول
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _signIn,
              child: _isLoading
                  ? SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          color: Theme.of(context).colorScheme.onPrimary, strokeWidth: 2),
                    )
                  : const Text('تسجيل دخول', style: TextStyle(fontSize: 17)),
            ),
          ),
          const SizedBox(height: 32),

          // رابط التسجيل
          Center(
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegistrationScreen()),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'ما عندك حساب؟ ',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    TextSpan(
                      text: 'سجّل معانا',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                        decorationColor: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _prefix() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text('+249',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface)),
      );
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── Login Option Tile ───────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class _LoginOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _LoginOptionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 24),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 16,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
