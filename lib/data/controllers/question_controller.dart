import 'package:dio/dio.dart';
import '../../core/network/api_exception.dart';
import '../models/question.dart';
import '../models/topic.dart';

class QuestionController {
  final Dio _dio;

  QuestionController({required this._dio});

  Future<QuestionModel> create({
    required String classroomId,
    required String text,
    required List<String> options,
    required int correctIndex,
    String? topicId,
  }) async {
    try {
      final res = await _dio.post('/classrooms/$classroomId/questions', data: {
        'text': text,
        'options': options,
        'correctIndex': correctIndex,
        'topicId': topicId,
      });
      final model = QuestionModel.fromJson(res.data as Map<String, dynamic>, classroomId: classroomId);
      return model;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<QuestionModel>> list(String classroomId, {int fetched = 0}) async {
    try {
      final res = await _dio.get('/classrooms/$classroomId/questions', queryParameters: {'fetched': fetched});
      final list = (res.data as List)
          .cast<Map<String, dynamic>>()
          .map((j) => QuestionModel.fromJson(j, classroomId: classroomId))
          .toList();
      return list;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuestionModel> update({
    required String classroomId,
    required String id,
    required String text,
    required List<String> options,
    required int correctIndex,
    String? topicId,
  }) async {
    try {
      final res = await _dio.put('/classrooms/$classroomId/questions/$id', data: {
        'text': text,
        'options': options,
        'correctIndex': correctIndex,
        'topicId': topicId,
      });
      final model = QuestionModel.fromJson(res.data as Map<String, dynamic>, classroomId: classroomId);
      return model;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deactivate({required String classroomId, required String id}) async {
    try {
      await _dio.delete('/classrooms/$classroomId/questions/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteQuestion({required String classroomId, required String id}) async {
    try {
      await _dio.delete('/classrooms/$classroomId/questions/$id/delete');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> reactivate({required String classroomId, required String id}) async {
    try {
      await _dio.post('/classrooms/$classroomId/questions/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<TopicModel>> listTopics(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/$classroomId/questions/topics');
      final list = (res.data as List).cast<Map<String, dynamic>>().map(TopicModel.fromJson).toList();
      return list;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<TopicModel> createTopic({required String classroomId, required String name}) async {
    try {
      final res = await _dio.post('/classrooms/$classroomId/questions/topics', data: {'name': name});
      final model = TopicModel.fromJson(res.data as Map<String, dynamic>);
      return model;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<TopicModel> renameTopic({required String classroomId, required String id, required String name}) async {
    try {
      final res = await _dio.put('/classrooms/$classroomId/questions/topics/$id', data: {'name': name});
      final model = TopicModel.fromJson(res.data as Map<String, dynamic>);
      return model;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteTopic({required String classroomId, required String id}) async {
    try {
      await _dio.delete('/classrooms/$classroomId/questions/topics/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
