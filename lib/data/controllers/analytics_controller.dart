import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../models/classroom_analytics.dart';

class AnalyticsController {
  final Dio _dio;
  AnalyticsController({required this._dio});

  Future<ClassroomAnalyticsModel> getClassroomAnalytics(String classroomId) async {
    try {
      // Keep both JSON decoding and nested DTO construction off the UI isolate.
      final response = await _dio.get<String>(
        '/classrooms/$classroomId/analytics',
        options: Options(responseType: ResponseType.plain),
      );
      final body = response.data;
      if (body == null) throw const FormatException('Analytics response was empty.');
      return await compute(_parseAnalyticsResponse, body);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

ClassroomAnalyticsModel _parseAnalyticsResponse(String responseBody) {
  return ClassroomAnalyticsModel.fromJson(
    jsonDecode(responseBody) as Map<String, dynamic>,
  );
}
