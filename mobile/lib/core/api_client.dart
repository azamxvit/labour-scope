import 'package:dio/dio.dart';

import 'config.dart';
import 'token_storage.dart';

/// Error with a message that can be shown to the user as is.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

/// Dio client: attaches the Bearer token and reports 401 on protected
/// requests, so the app can drop the session and return to login.
class ApiClient {
  ApiClient(this._tokens, {required this.onUnauthorized})
      : dio = Dio(BaseOptions(
          baseUrl: '${AppConfig.apiBase}/api',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Content-Type': 'application/json'},
        )) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _tokens.read();
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (error, handler) {
        final path = error.requestOptions.path;
        final isAuthFlow = path.contains('/auth/login') || path.contains('/auth/register');
        if (error.response?.statusCode == 401 && !isAuthFlow) onUnauthorized();
        handler.next(error);
      },
    ));
  }

  final TokenStorage _tokens;
  final Dio dio;
  final void Function() onUnauthorized;

  Future<T> call<T>(Future<Response<dynamic>> Function(Dio dio) request, T Function(dynamic data) parse) async {
    try {
      final res = await request(dio);
      return parse(res.data);
    } on DioException catch (e) {
      throw ApiException(_describe(e), statusCode: e.response?.statusCode);
    }
  }

  static String _describe(DioException e) {
    final detail = e.response?.data is Map ? (e.response!.data as Map)['detail'] : null;
    if (detail is String) return _translate(detail);
    if (detail is List && detail.isNotEmpty) return 'Проверьте заполнение полей';
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout =>
        'Сервер не отвечает',
      DioExceptionType.connectionError => 'Нет соединения с сервером',
      _ => 'Что-то пошло не так, попробуйте ещё раз',
    };
  }

  // Backend answers in English; the interface is Russian.
  static String _translate(String detail) => switch (detail) {
        'Incorrect username or password' => 'Неверное имя пользователя или пароль',
        'Email already registered' => 'Этот email уже зарегистрирован',
        'Username already taken' => 'Имя пользователя уже занято',
        'Incorrect old password' => 'Текущий пароль указан неверно',
        _ => detail,
      };
}
