import 'package:dio/dio.dart';

import '../../core/network/api_exception.dart';
import '../models/join_request.dart';

class JoinRequestController {
  final Dio _dio;

  JoinRequestController({required this._dio});

  Future<void> create(String classroomId) async {
    try {
      await _dio.post('/classrooms/$classroomId/join-requests');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<JoinRequestModel>> listPending(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/$classroomId/join-requests');
      final list = (res.data as List)
          .cast<Map<String, dynamic>>()
          .map(JoinRequestModel.fromJson)
          .toList();
      return list;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> approve({
    required String classroomId,
    required String requestId,
  }) async {
    try {
      await _dio.post(
        '/classrooms/$classroomId/join-requests/$requestId/approve',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> reject({
    required String classroomId,
    required String requestId,
  }) async {
    try {
      await _dio.post(
        '/classrooms/$classroomId/join-requests/$requestId/reject',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> clear(String classroomId) async {
    try {
      await _dio.delete('/classrooms/$classroomId/join-requests/clear');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
