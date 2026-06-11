import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Checks driver_details for [userId] and navigates accordingly.
/// - driver_details null OR is_approved == false → '/driver_onboarding'
/// - driver_details exists AND is_approved == true → '/driver_dashboard'
/// - Network error / timeout → '/driver_dashboard' + warning SnackBar
Future<void> navigateDriver(BuildContext context, String userId) async {
  try {
    final result = await Supabase.instance.client
        .from('driver_details')
        .select()
        .eq('user_id', userId)
        .maybeSingle()
        .timeout(const Duration(seconds: 10));

    if (!context.mounted) return;

    if (result == null || result['is_approved'] == false) {
      Navigator.pushNamedAndRemoveUntil(
          context, '/driver_onboarding', (_) => false);
    } else {
      Navigator.pushNamedAndRemoveUntil(
          context, '/driver_dashboard', (_) => false);
    }
  } catch (e) {
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(
        context, '/driver_dashboard', (_) => false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذر التحقق من حالة التوثيق')),
    );
  }
}
