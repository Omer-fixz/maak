/// ثوابت التطبيق المركزية
class AppConstants {
  AppConstants._();

  // ─── Supabase ─────────────────────────────────────────────────────────────
  static const String supabaseUrl = 'https://okbfpyfmdldbsmxjegdy.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_e_ll3kfNTRu8EOsyzr4wcQ_6Oeh0PPp';

  // ─── Deep Link (لتأكيد الإيميل) ──────────────────────────────────────────
  // هذا الـ scheme يجب أن يتطابق مع ما ضبطته في Supabase Auth → URL Configuration
  static const String redirectUrl = 'maak://auth/callback';

  // ─── App Info ─────────────────────────────────────────────────────────────
  static const String appName = 'معك';
  static const String appVersion = '1.0.0';

  // ─── Tables ───────────────────────────────────────────────────────────────
  static const String profilesTable = 'profiles';
  static const String tripsTable = 'trips';
  static const String bookingsTable = 'bookings';
}
