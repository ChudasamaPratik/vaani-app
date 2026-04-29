import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'secure_storage_service.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService(ref));

class ApiService {
  final Ref _ref;
  late final Dio _dio;

  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:5000/api/v1';

  ApiService(this._ref) {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token =
        await _ref.read(secureStorageProvider).getAccessToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            final token =
            await _ref.read(secureStorageProvider).getAccessToken();
            error.requestOptions.headers['Authorization'] =
            'Bearer $token';
            final response = await _dio.fetch(error.requestOptions);
            handler.resolve(response);
            return;
          }
        }
        handler.next(error);
      },
    ));
  }

  Future<Response> get(
      String path, {
        Map<String, dynamic>? queryParameters,
      }) =>
      _dio.get(path, queryParameters: queryParameters);

  Future<Response> post(String path, {dynamic data}) =>
      _dio.post(path, data: data);

  Future<Response> put(String path, {dynamic data}) =>
      _dio.put(path, data: data);

  Future<Response> delete(String path) => _dio.delete(path);

  Future<bool> _tryRefreshToken() async {
    try {
      final refreshToken =
      await _ref.read(secureStorageProvider).getRefreshToken();
      if (refreshToken == null) return false;

      // Separate Dio instance — avoids interceptor loop
      final response = await Dio().post(
        '$baseUrl/auth/refresh-token',
        data: {'refreshToken': refreshToken},
      );

      final newToken = response.data['data']['accessToken'] as String;
      await _ref.read(secureStorageProvider).saveAccessToken(newToken);
      return true;
    } catch (_) {
      await _ref.read(secureStorageProvider).clearAll();
      return false;
    }
  }
}