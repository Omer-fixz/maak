import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey    = GlobalKey<FormState>();
  final _nameCtrl   = TextEditingController();
  final _identifierCtrl = TextEditingController();
  final _passCtrl   = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _isLoading  = false;
  bool _obscure    = true;
  bool _isEmail    = false;
  String _role     = 'passenger';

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
    _nameCtrl.dispose();
    _identifierCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  /// تجهيز المعرف لـ Supabase
  String _getFinalIdentifier(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('@')) return trimmed;
    final clean = trimmed.replaceAll(RegExp(r'\s+'), '');
    return '$clean@maak.app';
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final finalEmail = _getFinalIdentifier(_identifierCtrl.text);
    final phoneValue = _isEmail ? null : '+249${_identifierCtrl.text.trim()}';

    try {
      // ① إنشاء الحساب
      final res = await Supabase.instance.client.auth.signUp(
        email: finalEmail,
        password: _passCtrl.text,
        data: {
          'full_name': _nameCtrl.text.trim(),
          'user_role': _role,
        },
      );

      if (res.user == null) {
        _showError('فشل إنشاء الحساب، حاول مجدداً');
        return;
      }

      // ② حفظ البيانات في profiles
      await Supabase.instance.client.from('profiles').upsert({
        'id': res.user!.id,
        'full_name': _nameCtrl.text.trim(),
        'phone': phoneValue,
        'email': _isEmail ? _identifierCtrl.text.trim() : finalEmail,
        'user_role': _role,
        'is_verified': false,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'id');

      // ③ _AuthGate يتولى التوجيه تلقائياً إذا session موجود
      // إذا email confirmation مفعّل في Supabase → نعرض رسالة
      if (!mounted) return;
      if (res.session == null) {
        _showInfo(
          'تم إنشاء الحساب!\nتحقق من بريدك الإلكتروني لتأكيد الحساب.',
        );
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      // ترجمة رسائل Supabase الشائعة
      String msg = e.message;
      if (msg.contains('already registered') || msg.contains('already been registered')) {
        msg = 'هذا الحساب مسجّل مسبقاً. جرّب تسجيل الدخول';
      } else if (msg.contains('invalid') && msg.contains('email')) {
        msg = 'البريد الإلكتروني غير صحيح';
      } else if (msg.contains('weak password') || msg.contains('too short')) {
        msg = 'كلمة المرور ضعيفة جداً';
      }
      _showError(msg);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      debugPrint('[Register] DB error: ${e.code} — ${e.message}');
      _showError('خطأ في حفظ البيانات. حاول مرة أخرى');
    } catch (e) {
      if (!mounted) return;
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('socketexception') ||
          errorStr.contains('host lookup') ||
          errorStr.contains('connection refused') ||
          errorStr.contains('network is unreachable')) {
        _showError('لا يوجد اتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى');
      } else if (errorStr.contains('timeout') || errorStr.contains('timed out')) {
        _showError('انتهت مهلة الاتصال. حاول مرة أخرى');
      } else if (errorStr.contains('certificate') || errorStr.contains('handshake')) {
        _showError('خطأ في الاتصال الآمن. تحقق من إعدادات الشبكة');
      } else {
        debugPrint('[Register] Unexpected error: $e');
        _showError('حدث خطأ غير متوقع. حاول مرة أخرى');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );

  void _showInfo(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.white,
      appBar: AppBar(title: const Text('إنشاء حساب جديد')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),

              // الاسم الكامل
              _field(
                ctrl: _nameCtrl,
                label: 'الاسم الكامل',
                icon: Icons.person_outline_rounded,
                action: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'أدخل اسمك الكامل' : null,
              ),
              const SizedBox(height: 16),

              // المعرف (بريد أو هاتف)
              TextFormField(
                controller: _identifierCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: _dec(
                  _isEmail ? 'البريد الإلكتروني' : 'رقم الهاتف',
                  _isEmail ? Icons.email_outlined : Icons.phone_android_rounded,
                  prefix: _isEmail ? null : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: const Text('+249',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark)),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'يرجى إدخال البيانات';
                  if (!_isEmail && v.trim().length < 9) return 'رقم الهاتف قصير جداً';
                  if (_isEmail && !v.contains('.')) return 'البريد الإلكتروني غير صحيح';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // كلمة المرور
              TextFormField(
                controller: _passCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.next,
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
                validator: (v) => (v == null || v.length < 6)
                    ? 'كلمة المرور 6 أحرف على الأقل'
                    : null,
              ),
              const SizedBox(height: 16),

              // تأكيد كلمة المرور
              TextFormField(
                controller: _confirmCtrl,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _register(),
                decoration:
                    _dec('تأكيد كلمة المرور', Icons.lock_outline_rounded),
                validator: (v) =>
                    v != _passCtrl.text ? 'كلمتا المرور غير متطابقتين' : null,
              ),
              const SizedBox(height: 20),

              // اختيار الدور
              const Text('أنا:',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _roleChip('passenger', 'راكب',
                      Icons.person_rounded),
                  const SizedBox(width: 12),
                  _roleChip('driver', 'سائق',
                      Icons.drive_eta_rounded),
                ],
              ),
              const SizedBox(height: 32),

              // زر التسجيل
              ElevatedButton(
                onPressed: _isLoading ? null : _register,
                child: _isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: AppTheme.white, strokeWidth: 2),
                      )
                    : const Text('إنشاء الحساب'),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('لديك حساب؟ ',
                      style: TextStyle(color: AppTheme.textLight)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text('سجّل دخولك',
                        style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleChip(String value, String label, IconData icon) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _role = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: _role == value
                  ? AppTheme.primaryColor
                  : AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _role == value
                    ? AppTheme.primaryColor
                    : Colors.grey.shade300,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    color: _role == value
                        ? AppTheme.white
                        : AppTheme.textLight,
                    size: 20),
                const SizedBox(width: 8),
                Text(label,
                    style: TextStyle(
                        color: _role == value
                            ? AppTheme.white
                            : AppTheme.textDark,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      );

  Widget _field({
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
    TextInputAction action = TextInputAction.next,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        controller: ctrl,
        textInputAction: action,
        decoration: _dec(label, icon),
        validator: validator,
      );

  InputDecoration _dec(String label, IconData icon,
      {Widget? prefix, Widget? suffix}) =>
      InputDecoration(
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
            borderSide:
                const BorderSide(color: AppTheme.primaryColor, width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red)),
      );
}
