import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/models/profile_model.dart';
import 'package:maak/core/constants.dart';
import 'package:maak/main.dart' show kDevMode;

class ProfileService {
  final _supabase = Supabase.instance.client;

  String get currentUserId {
    if (kDevMode) return AppConstants.dummyUserId;
    return _supabase.auth.currentUser?.id ?? '';
  }

  Future<ProfileModel?> getProfile(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
      return ProfileModel.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  Future<void> ensureProfileExists() async {
    if (!kDevMode) return;

    final userId = AppConstants.dummyUserId;
    final profile = await getProfile(userId);

    if (profile == null) {
      // Create dummy profile if not exists
      // Note: If there's a FK to auth.users, this might still fail
      // unless RLS/FK constraints are relaxed or a user exists.
      await _supabase.from('profiles').insert({
        'id': userId,
        'full_name': 'Omer Kamal',
        'user_role': 'driver',
        'phone_number': '+249123456789',
        'available_payment_apps': ['Cash', 'My Cash'],
        'is_verified': true,
      });
    }
  }

  Future<void> updatePaymentApps(String userId, List<String> apps) async {
    await _supabase
        .from('profiles')
        .update({'available_payment_apps': apps})
        .eq('id', userId);
  }

  Future<void> updateRole(String userId, String role) async {
    await _supabase
        .from('profiles')
        .update({'user_role': role})
        .eq('id', userId);
  }
}
