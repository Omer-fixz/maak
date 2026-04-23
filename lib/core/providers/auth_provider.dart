import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/main.dart' show kDevMode;
import 'package:maak/models/user_model.dart';
import 'package:maak/services/auth_service.dart';
import 'package:maak/services/otp_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final otpServiceProvider   = Provider<OtpService>((ref)  => OtpService());

// ─── Mock Profile (DEV MODE) ──────────────────────────────────────────────────

// 🚧 DEV: غيّر الـ role هنا أو من الـ Drawer في التطبيق
const _kMockProfiles = {
  'client': UserModel(
    id: 'dev-client',
    fullName: 'Omer Dev',
    phone: '+249912345678',
    email: '0912345678@maak.app',
    role: 'client',
    isVerified: true,
    currentLat: 15.5007,
    currentLng: 32.5599,
  ),
  'driver': UserModel(
    id: 'dev-driver',
    fullName: 'Ahmed Driver',
    phone: '+249987654321',
    email: '0987654321@maak.app',
    role: 'driver',
    isVerified: true,
    currentLat: 15.5107,
    currentLng: 32.5699,
    availablePaymentApps: ['cash', 'bankak', 'fawry'],
  ),
  'admin': UserModel(
    id: 'dev-admin',
    fullName: 'Admin Maak',
    phone: '+249900000000',
    email: 'admin@maak.app',
    role: 'admin',
    isVerified: true,
  ),
};

/// Provider للـ role الحالي في DEV MODE — يمكن تغييره من الـ Drawer
final devRoleProvider = StateProvider<String>((ref) => 'client');

// ─── Current Profile Provider ─────────────────────────────────────────────────

final currentProfileProvider = FutureProvider<UserModel?>((ref) async {
  // 🚧 DEV MODE: ارجع الـ mock بناءً على الـ role المختار
  if (kDevMode) {
    final role = ref.watch(devRoleProvider);
    return _kMockProfiles[role];
  }

  // ✅ PROD: اجلب من Supabase
  final supabase = Supabase.instance.client;
  final user = supabase.auth.currentUser;
  if (user == null) return null;

  try {
    final data = await supabase
        .from('profiles')
        .select(
            'id, email, phone, full_name, role, is_verified, current_lat, current_lng, available_payment_apps, created_at')
        .eq('id', user.id)
        .single();
    return UserModel.fromJson(data);
  } catch (_) {
    return UserModel(
      id: user.id,
      email: user.email,
      fullName: user.userMetadata?['full_name'] as String?,
      role: user.userMetadata?['role'] as String? ?? 'client',
    );
  }
});

// ─── OTP Auth State ───────────────────────────────────────────────────────────

enum AuthStatus { idle, loading, otpSent, verified, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? phone;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.idle,
    this.user,
    this.phone,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? phone,
    String? errorMessage,
  }) =>
      AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        phone: phone ?? this.phone,
        errorMessage: errorMessage ?? this.errorMessage,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;
  final OtpService _otpService;

  AuthNotifier(this._authService, this._otpService) : super(const AuthState());

  Future<void> sendOtp(String phone) async {
    state = state.copyWith(status: AuthStatus.loading, phone: phone);
    final success = await _otpService.sendOtp(phone);
    state = state.copyWith(
      status: success ? AuthStatus.otpSent : AuthStatus.error,
      errorMessage: success ? null : 'فشل إرسال الرمز، تحقق من الرقم',
    );
  }

  Future<void> verifyOtp(String otp) async {
    if (state.phone == null) return;
    state = state.copyWith(status: AuthStatus.loading);
    final result = await _authService.verifyPhoneOtp(state.phone!, otp);
    if (result.isFailure) {
      state = state.copyWith(
          status: AuthStatus.error, errorMessage: result.errorMessage);
      return;
    }
    final profile = await _authService.getCurrentUserProfile();
    state = state.copyWith(
      status: AuthStatus.verified,
      user: profile,
    );
  }

  void reset() => state = const AuthState();
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.read(authServiceProvider),
    ref.read(otpServiceProvider),
  );
});
