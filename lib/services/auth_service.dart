import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:maak/core/constants.dart';
import 'package:maak/models/user_model.dart';
import 'package:maak/services/notification_service.dart';

class AuthService {
  final _supabase = Supabase.instance.client;

  // ─── Getters ──────────────────────────────────────────────────────────────

  User? get currentUser => _supabase.auth.currentUser;
  bool get isLoggedIn => currentUser != null;
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // ─── Sign Up ──────────────────────────────────────────────────────────────

  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    String? fullName,
    String? phone,
    String userRole = 'passenger',
  }) async {
    try {
      final res = await _supabase.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: AppConstants.redirectUrl,
        data: {
          'full_name': fullName ?? '',
          'user_role': userRole,
        },
      );

      if (res.user == null) return AuthResult.failure('فشل إنشاء الحساب');

      await _upsertProfile(
        userId: res.user!.id,
        email: email,
        fullName: fullName,
        phone: phone,
        userRole: userRole,
      );

      if (res.session != null) {
        await NotificationService().updateToken();
        return AuthResult.success(res.user!);
      }
      return AuthResult.needsConfirmation(res.user!);
    } on AuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e.message));
    } catch (e) {
      return AuthResult.failure('خطأ غير متوقع: ${e.toString()}');
    }
  }

  // ─── Sign In ──────────────────────────────────────────────────────────────

  Future<AuthResult> signInWithEmail(String email, String password) async {
    try {
      final res = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (res.user == null) return AuthResult.failure('بيانات غير صحيحة');
      
      await NotificationService().updateToken();

      final profile = await getCurrentUserProfile();
      return AuthResult.success(res.user!, role: profile?.userRole);
    } on AuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e.message));
    } catch (e) {
      return AuthResult.failure('خطأ غير متوقع: ${e.toString()}');
    }
  }

  // ─── Reset Password ───────────────────────────────────────────────────────

  Future<AuthResult> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: AppConstants.redirectUrl,
      );
      return AuthResult.success(null);
    } on AuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e.message));
    } catch (e) {
      return AuthResult.failure('خطأ غير متوقع: ${e.toString()}');
    }
  }

  // ─── Phone OTP (True Supabase Phone Auth) ──────────────────────────────────

  Future<AuthResult> sendPhoneOtp(String phone) async {
    try {
      await _supabase.auth.signInWithOtp(phone: phone);
      return AuthResult.success(null);
    } on AuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e.message));
    } catch (e) {
      return AuthResult.failure('خطأ غير متوقع: ${e.toString()}');
    }
  }

  Future<AuthResult> verifyPhoneOtp(String phone, String otp) async {
    try {
      final res = await _supabase.auth.verifyOTP(
        phone: phone,
        token: otp,
        type: OtpType.sms,
      );
      if (res.user == null) return AuthResult.failure('رمز غير صحيح');
      
      // Upsert profile if they are new, default role 'passenger'
      await _upsertProfile(userId: res.user!.id, phone: phone, userRole: 'passenger');
      await NotificationService().updateToken();

      return AuthResult.success(res.user!);
    } on AuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e.message));
    } catch (e) {
      return AuthResult.failure('خطأ غير متوقع: ${e.toString()}');
    }
  }

  // ─── Profile ──────────────────────────────────────────────────────────────

  Future<UserModel?> getCurrentUserProfile() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    try {
      final data = await _supabase
          .from(AppConstants.profilesTable)
          .select()
          .eq('id', uid)
          .single();
      return UserModel.fromJson(data);
    } catch (e) {
      debugPrint('[AuthService] getCurrentUserProfile error: $e');
      return null;
    }
  }

  Future<void> _upsertProfile({
    required String userId,
    String? email,
    String? fullName,
    String? phone,
    String userRole = 'passenger',
  }) async {
    try {
      // Use raw upsert to ensure we don't overwrite if it exists and we only have partial data
      // So first we check if exists
      final existing = await _supabase.from(AppConstants.profilesTable).select('id, user_role').eq('id', userId).maybeSingle();
      
      if (existing == null) {
        // Insert new
        await _supabase.from(AppConstants.profilesTable).insert({
          'id': userId,
          'email': email,
          'full_name': fullName ?? '',
          'phone': phone,
          'user_role': userRole,
          'is_verified': false,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      } else {
        // Update if fields are provided
        final updates = <String, dynamic>{
          'updated_at': DateTime.now().toIso8601String(),
        };
        if (email != null) updates['email'] = email;
        if (phone != null) updates['phone'] = phone;
        if (fullName != null) updates['full_name'] = fullName;
        
        await _supabase.from(AppConstants.profilesTable).update(updates).eq('id', userId);
      }
    } catch (e) {
      debugPrint('[AuthService] _upsertProfile error: $e');
    }
  }

  // ─── Sign Out ─────────────────────────────────────────────────────────────

  Future<void> signOut() async => _supabase.auth.signOut();

  // ─── WhatsApp ─────────────────────────────────────────────────────────────

  static Future<bool> connectToWhatsApp(
    String phone, {
    String? tripOrigin,
    String? tripDestination,
    String? message,
  }) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    final text = message ??
        'السلام عليكم،\nأنا مهتم بالرحلة'
            '${tripOrigin != null ? ' من $tripOrigin' : ''}'
            '${tripDestination != null ? ' إلى $tripDestination' : ''}.\n'
            'هل المقعد لا يزال متاحاً؟';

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

  // ─── Helpers ──────────────────────────────────────────────────────────────

  String _mapAuthError(String message) {
    final m = message.toLowerCase();
    if (m.contains('invalid login')) return 'الإيميل أو كلمة المرور غير صحيحة';
    if (m.contains('email not confirmed')) return 'يرجى تأكيد بريدك الإلكتروني أولاً';
    if (m.contains('user already registered')) return 'هذا الإيميل مسجل مسبقاً';
    if (m.contains('already registered')) return 'هذا الإيميل مسجل مسبقاً';
    if (m.contains('password')) return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';

    if (m.contains('rate limit')) {
      final secondsMatch = RegExp(r'(\d+)\s+seconds').firstMatch(m);
      if (secondsMatch != null) {
        final seconds = secondsMatch.group(1);
        return 'لقد تجاوزت عدد المحاولات المسموح بها. يرجى الانتظار $seconds ثانية والمحاولة مرة أخرى.';
      }
      return 'محاولات كثيرة جداً، يرجى الانتظار قليلاً.';
    }

    if (m.contains('invalid phone')) return 'رقم الهاتف غير صحيح';
    if (m.contains('otp')) return 'رمز التحقق غير صحيح أو منتهي الصلاحية';
    return message;
  }
}

// ─── AuthResult ───────────────────────────────────────────────────────────────

enum AuthResultStatus { success, failure, needsConfirmation }

class AuthResult {
  final AuthResultStatus status;
  final User? user;
  final String? errorMessage;
  final String? role;

  const AuthResult._({
    required this.status,
    this.user,
    this.errorMessage,
    this.role,
  });

  factory AuthResult.success(User? user, {String? role}) =>
      AuthResult._(status: AuthResultStatus.success, user: user, role: role);

  factory AuthResult.needsConfirmation(User user) =>
      AuthResult._(status: AuthResultStatus.needsConfirmation, user: user);

  factory AuthResult.failure(String message) =>
      AuthResult._(status: AuthResultStatus.failure, errorMessage: message);

  bool get isSuccess => status == AuthResultStatus.success;
  bool get isNeedsConfirmation => status == AuthResultStatus.needsConfirmation;
  bool get isFailure => status == AuthResultStatus.failure;
}
