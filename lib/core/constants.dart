import 'package:flutter_dotenv/flutter_dotenv.dart';

/// ثوابت التطبيق المركزية - معدلة لتقرأ من ملف .env
class AppConstants {
  AppConstants._();

  // ─── Supabase ─────────────────────────────────────────────────────────────
  static String get supabaseUrl => dotenv.get('SUPABASE_URL', fallback: '');
  static String get supabaseAnonKey => dotenv.get('SUPABASE_ANON_KEY', fallback: '');

  // ─── Deep Link ───────────────────────────────────────────────────────────
  static String get redirectUrl => dotenv.get('REDIRECT_URL', fallback: 'maak://auth/callback');

  // ─── App Info ─────────────────────────────────────────────────────────────
  static const String appName = 'ماشي!';
  static const String appVersion = '1.0.0';

  // ─── Cloudinary ───────────────────────────────────────────────────────────
  static String get cloudinaryCloudName => dotenv.get('CLOUDINARY_CLOUD_NAME', fallback: '');
  static String get cloudinaryApiKey => dotenv.get('CLOUDINARY_API_KEY', fallback: '');
  static String get cloudinaryApiSecret => dotenv.get('CLOUDINARY_API_SECRET', fallback: '');
  static String get cloudinaryUploadPreset => dotenv.get('CLOUDINARY_UPLOAD_PRESET', fallback: 'user_assets_preset');

  // ─── Tables ───────────────────────────────────────────────────────────────
  static const String profilesTable = 'profiles';
  static const String tripsTable = 'trips';
  static const String bookingsTable = 'bookings';

  // ─── Dev Config ───────────────────────────────────────────────────────────
  static const String dummyUserId = '9f583f76-963d-425b-8f35-a13123896561';

  // ─── Payment Config ────────────────────────────────────────────────────────
  static const List<Map<String, dynamic>> kPaymentApps = [
    {'id': 'syberpay', 'name': 'SyberPay', 'icon': 'assets/icons/syberpay.png'},
    {'id': 'fawry', 'name': 'Fawry', 'icon': 'assets/icons/fawry.png'},
    {'id': 'bok', 'name': 'Bank of Khartoum', 'icon': 'assets/icons/bok.png'},
  ];
}
