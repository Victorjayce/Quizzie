import 'package:dio/dio.dart';

import '../constants.dart';
import '../storage/token_store.dart';

const _apiConnectTimeout = Duration(seconds: 20);
const _apiSendTimeout = Duration(seconds: 20);
const _apiReceiveTimeout = Duration(seconds: 25);

class ApiClient {
  final Dio dio;
  final TokenStore _tokens;
  final Future<void> Function() onAuthFailure;

  ApiClient({required this._tokens, required this.onAuthFailure})
    : dio = Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          contentType: 'application/json',
          connectTimeout: _apiConnectTimeout,
          sendTimeout: _apiSendTimeout,
          receiveTimeout: _apiReceiveTimeout,
        ),
      ) {
    dio.interceptors.add(_AuthRefreshInterceptor(_tokens, onAuthFailure));
  }
}

class _AuthRefreshInterceptor extends QueuedInterceptor {
  final TokenStore _tokens;
  final Future<void> Function() _onAuthFailure;

  _AuthRefreshInterceptor(this._tokens, this._onAuthFailure);

  static final _refreshDio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      contentType: 'application/json',
      connectTimeout: _apiConnectTimeout,
      sendTimeout: _apiSendTimeout,
      receiveTimeout: _apiReceiveTimeout,
    ),
  );

  Future<Response<dynamic>> _refresh() async {
    final access = await _tokens.accessToken;
    final refresh = await _tokens.refreshToken;
    if (access == null || refresh == null) throw StateError('missing tokens');
    final res = await _refreshDio.post(
      '/Auth/refresh-token',
      data: {'token': access, 'refreshToken': refresh},
    );
    final data = res.data as Map<String, dynamic>;
    await _tokens.save(
      access: data['token'] as String,
      refresh: data['refreshToken'] as String,
      expiresAt: DateTime.parse(data['expiresIn'] as String),
    );
    return res;
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokens.accessToken;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) return handler.next(err);

    final path = err.requestOptions.path.toLowerCase();
    if (path.startsWith('/auth/refresh-token') ||
        path.startsWith('/auth/login') ||
        path.startsWith('/auth/signup')) {
      return handler.next(err);
    }
    try {
      await _refresh();
    } catch (_) {
      await _tokens.clear();
      await _onAuthFailure();
      return handler.next(err);
    }
    // Retry once
    final req = err.requestOptions;
    final newToken = await _tokens.accessToken;
    if (newToken != null) req.headers['Authorization'] = 'Bearer $newToken';
    try {
      final retry = await Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: _apiConnectTimeout,
          sendTimeout: _apiSendTimeout,
          receiveTimeout: _apiReceiveTimeout,
        ),
      ).fetch(req);
      return handler.resolve(retry);
    } on DioException catch (e) {
      return handler.next(e);
    }
  }
}
