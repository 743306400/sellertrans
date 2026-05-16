import 'package:dio/dio.dart';

import '../log/log_manager.dart';

class BaseProvider {
  late Dio _dio;

  BaseProvider() {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 10),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onError: (error, handler) {
        LogManager.error('HTTP Error: ${error.message}', error);
        handler.next(error);
      },
    ));
  }

  /// 动态更新 baseUrl 和 headers（用户切换 API 提供商时调用）
  void updateConfig({required String baseUrl, required String apiKey}) {
    _dio.options.baseUrl = baseUrl;
    _dio.options.headers = {
      'Authorization': 'Bearer $apiKey',
      'Content-Type': 'application/json',
    };
  }

  Future<Response> post(String path, dynamic data) async {
    return _dio.post(path, data: data);
  }

  Future<Response> get(String path, {Map<String, dynamic>? params}) async {
    return _dio.get(path, queryParameters: params);
  }

  /// 统一处理响应，返回实体
  Future<T?> unifyProcess<T>(Response response,
      {Function? fromJson}) async {
    try {
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e, stack) {
      LogManager.error('unifyProcess error', e, stack);
      return null;
    }
  }
}
