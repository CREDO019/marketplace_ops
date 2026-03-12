import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';

class ApiClient {
  final Dio dio;
  String? _token;

  ApiClient()
    : dio = Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: const {'Accept': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final path = options.path;
          final normalized = _normalizePath(path);
          if (normalized != path) {
            options.path = normalized;
          }
          handler.next(options);
        },
      ),
    );
  }

  static String _normalizePath(String path) {
    const httpPrefix = 'http://';
    const httpsPrefix = 'https://';
    if (path.startsWith(httpPrefix) || path.startsWith(httpsPrefix)) {
      return path;
    }
    return path.startsWith('/') ? path.substring(1) : path;
  }

  void updateToken(String? token) {
    _token = token;
    if (token == null || token.isEmpty) {
      dio.options.headers.remove('Authorization');
    } else {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query}) {
    return dio.get(_normalizePath(path), queryParameters: query);
  }

  Future<Response<dynamic>> post(String path, {dynamic data}) {
    return dio.post(_normalizePath(path), data: data);
  }

  Future<Response<dynamic>> patch(String path, {dynamic data}) {
    return dio.patch(_normalizePath(path), data: data);
  }
}
