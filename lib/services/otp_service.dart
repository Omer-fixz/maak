import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:maak/core/config/supabase_config.dart';

class OtpService {
  /// يرسل OTP عبر الواتساب من خلال سيرفر أوراكل
  Future<bool> sendOtp(String phone) async {
    try {
      final response = await http.post(
        Uri.parse(SupabaseConfig.otpApiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone}),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// يتحقق من OTP المدخل مع السيرفر
  Future<bool> verifyOtp(String phone, String otp) async {
    try {
      final response = await http.post(
        Uri.parse('${SupabaseConfig.otpApiUrl}/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone, 'otp': otp}),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
