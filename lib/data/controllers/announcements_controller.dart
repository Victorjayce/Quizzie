// lib/data/controllers/announcement_controller.dart
import 'package:dio/dio.dart';

import '../../core/network/api_exception.dart';
import '../models/announcement.dart';

class AnnouncementController {
  final Dio _dio;

  AnnouncementController({required this._dio});

  Future<List<AnnouncementModel>> list(
    String classroomId, {
    int fetched = 0,
  }) async {
    try {
      final res = await _dio.get(
        '/classrooms/$classroomId/announcements',
        queryParameters: {'fetched': fetched},
      );
      return (res.data as List)
          .cast<Map<String, dynamic>>()
          .map((j) => AnnouncementModel.fromJson(j, classroomId: classroomId))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<AnnouncementModel> create({
    required String classroomId,
    required String content,
    bool hasAttachments = false,
  }) async {
    try {
      final res = await _dio.post(
        '/classrooms/$classroomId/announcements',
        data: {'content': content, 'hasAttachments': hasAttachments},
      );
      return AnnouncementModel.fromJson(
        res.data as Map<String, dynamic>,
        classroomId: classroomId,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> markRead({
    required String classroomId,
    required String announcementId,
  }) async {
    try {
      await _dio.post(
        '/classrooms/$classroomId/announcements/$announcementId/read',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> setPinned({
    required String classroomId,
    required String id,
    required bool pinned,
  }) async {
    try {
      // FIXED: Using PUT and the correct route structure from the architecture
      await _dio.put(
        '/classrooms/$classroomId/announcements/pin',
        data: {'pinned': pinned, 'id': id},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> setReaction({
    required String classroomId,
    required String id,
    required String emoji,
  }) async {
    try {
      // FIXED: Using PUT and the correct route structure from the architecture
      await _dio.put(
        '/classrooms/$classroomId/announcements/reaction',
        data: {'emoji': emoji, 'id': id},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> delete({
    required String classroomId,
    required String announcementId,
  }) async {
    try {
      await _dio.delete('/classrooms/$classroomId/announcements/$announcementId');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
