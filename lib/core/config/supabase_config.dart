import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';

/// Singleton يحمل كل إعدادات التطبيق ودوال الاتصال
class SupabaseConfig {
  // ─── Singleton ────────────────────────────────────────────────────────────
  SupabaseConfig._();
  static final SupabaseConfig instance = SupabaseConfig._();

  // ─── Supabase ─────────────────────────────────────────────────────────────
  // يتم جلب القيم الآن من AppConstants التي تقرأ من .env
  final String supabaseUrl = AppConstants.supabaseUrl;
  final String supabaseAnonKey = AppConstants.supabaseAnonKey;

  // ─── Oracle Server ────────────────────────────────────────────────────────
  final String _otpApiUrl = 'YOUR_ORACLE_SERVER_URL/send-otp';
  final String _livenessApiUrl = 'YOUR_ORACLE_SERVER_URL/verify-liveness';

  // ─── Static shortcuts (للاستخدام بدون instance) ──────────────────────────
  static String get url => instance.supabaseUrl;
  static String get anonKey => instance.supabaseAnonKey;
  static String get otpApiUrl => instance._otpApiUrl;
  static String get livenessApiUrl => instance._livenessApiUrl;

  // ─── WhatsApp ─────────────────────────────────────────────────────────────

  /// يفتح واتساب مباشرة مع رسالة جاهزة
  static Future<bool> connectToWhatsApp(
    String phone, {
    String? message,
  }) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    final text = message ?? 'السلام عليكم، أنا مهتم بالرحلة. هل المقعد متاح؟';
    final encoded = Uri.encodeComponent(text);

    final appUri = Uri.parse('whatsapp://send?phone=$cleanPhone&text=$encoded');
    final webUri = Uri.parse('https://wa.me/$cleanPhone?text=$encoded');

    if (await canLaunchUrl(appUri)) {
      await launchUrl(appUri);
      return true;
    }

    if (await canLaunchUrl(webUri)) {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
      return true;
    }

    return false;
  }
}
