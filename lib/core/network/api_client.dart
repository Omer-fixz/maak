import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/secure_storage_service.dart';

class ApiClient {
  final Dio dio;
  final SecureStorageService _storage;

  ApiClient(this.dio, this._storage) {
    dio.options.baseUrl = 'https://api.maak-delivery.com'; // Replace with actual base URL
    dio.options.connectTimeout = const Duration(seconds: 15);
    dio.options.receiveTimeout = const Duration(seconds: 15);

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.getToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        // Add localization header
        options.headers['Accept-Language'] = 'ar'; // Default to Arabic for Sudan
        return handler.next(options);
      },
      onError: (DioException e, handler) async {
        if (e.response?.statusCode == 401) {
          // Handle Unauthorized - e.g., logout or refresh token
          await _storage.deleteToken();
        }
        return handler.next(e);
      },
    ));
    
    // Add logging interceptor in debug mode
    dio.interceptors.add(LogInterceptor(responseBody: true, requestBody: true));
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return ApiClient(Dio(), storage);
});
