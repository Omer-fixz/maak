/// ثوابت التطبيق المركزية
class AppConstants {
  AppConstants._();

  // ─── Supabase ─────────────────────────────────────────────────────────────
  static const String supabaseUrl = 'https://okbfpyfmdldbsmxjegdy.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9rYmZweWZtZGxkYnNteGplZ2R5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzY2MTI5NzgsImV4cCI6MjA5MjE4ODk3OH0.mRXixQSz20WQrKbH31yucA55mRRnHEmNg6aZKjVMmsk';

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

  // ─── Dev Config ───────────────────────────────────────────────────────────
  static const String dummyUserId = '9f583f76-963d-425b-8f35-a13123896561';
}
