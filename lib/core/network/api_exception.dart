import 'package:dio/dio.dart';

enum ApiErrorKind { unauthorized, forbidden, notFound, conflict, unsupportedMedia, network, unknown }

class ApiException implements Exception {
  final ApiErrorKind kind;
  final int? statusCode;
  final String message;
  final Object? raw;

  ApiException(this.kind, {this.statusCode, required this.message, this.raw});

  String? get responseMessage => _messageFromBody(raw);

  String get userMessage => kind == ApiErrorKind.network
      ? 'Could not reach the server. Check your connection and try again.'
      : responseMessage ?? message;

  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final noResponse = e.response == null;
    if (noResponse &&
        (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.unknown)) {
      return ApiException(
        ApiErrorKind.network,
        message: 'Could not reach the server. Check your connection and try again.',
      );
    }

    final message = _messageFromBody(body) ??
        (e.message?.trim().isNotEmpty == true ? e.message!.trim() : 'Unknown error');

    switch (status) {
      case 401: return ApiException(ApiErrorKind.unauthorized, statusCode: status, message: message, raw: body);
      case 403: return ApiException(ApiErrorKind.forbidden, statusCode: status, message: message, raw: body);
      case 404: return ApiException(ApiErrorKind.notFound, statusCode: status, message: message, raw: body);
      case 409: return ApiException(ApiErrorKind.conflict, statusCode: status, message: message, raw: body);
      case 415: return ApiException(ApiErrorKind.unsupportedMedia, statusCode: status, message: message, raw: body);
    }
    return ApiException(ApiErrorKind.unknown, statusCode: status, message: message, raw: body);
  }
}

String? _messageFromBody(Object? body) {
  if (body is String && body.trim().isNotEmpty) return body.trim();
  if (body is Map) {
    for (final key in ['error', 'message', 'title', 'detail']) {
      final value = body[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
  }
  return null;
}