import 'package:dio/dio.dart';

import '../../core/constants.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/blob_client.dart';
import '../dto/upload_url_dto.dart';
import '../models/classroom.dart';
import '../models/classroom_member.dart';

class ClassroomController {
  final Dio _dio;
  final BlobClient _blob;

  ClassroomController({required this._dio, required this._blob});

  Future<ClassroomModel> create(String name) async {
    try {
      final res = await _dio.post('/classrooms', data: {'name': name});
      return ClassroomModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<ClassroomModel>> listMine() async {
    try {
      final res = await _dio.get('/classrooms');
      return (res.data as List)
          .cast<Map<String, dynamic>>()
          .map(ClassroomModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> markQuizzesViewed(String classroomId) async {
    try {
      await _dio.post('/classrooms/$classroomId/quizzes/viewed');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ClassroomModel> get(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/$classroomId');
      return ClassroomModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<ClassroomMemberModel>> listMembers(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/$classroomId/members');
      return (res.data as List)
          .cast<Map<String, dynamic>>()
          .map(ClassroomMemberModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ClassroomModel> getByJoinCode(String joinCode) async {
    try {
      final res = await _dio.get(
        '/classrooms/get-classroom/${Uri.encodeComponent(joinCode)}',
      );
      return ClassroomModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ClassroomModel> updateName({
    required String classroomId,
    required String name,
  }) async {
    try {
      final res = await _dio.put(
        '/classrooms/$classroomId/update-name',
        data: {'name': name},
      );
      return ClassroomModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ClassroomModel> updateImage({
    required String classroomId,
    required String imageBlobPath,
  }) async {
    try {
      final res = await _dio.put(
        '/classrooms/$classroomId/update-image',
        data: {'imageBlobPath': imageBlobPath},
      );
      return ClassroomModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UploadUrlDto> requestImageUpload({
    required String classroomId,
    required String contentType,
    required int sizeBytes,
  }) async {
    try {
      final res = await _dio.post(
        '/classrooms/$classroomId/image/get-url',
        data: {'contentType': contentType, 'sizeBytes': sizeBytes},
      );
      return UploadUrlDto.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Requests an upload URL, uploads the bytes, and confirms via update-image.
  Future<ClassroomModel> uploadImage({
    required String classroomId,
    required List<int> bytes,
    required String contentType,
  }) async {
    final upload = await requestImageUpload(
      classroomId: classroomId,
      contentType: contentType,
      sizeBytes: bytes.length,
    );
    await _blob.uploadToSas(
      uploadUrl: upload.uploadUrl,
      bytes: bytes,
      contentType: contentType,
    );
    return updateImage(
      classroomId: classroomId,
      imageBlobPath: upload.blobPath,
    );
  }

  Future<void> leave(String classroomId) async {
    try {
      await _dio.post('/classrooms/$classroomId/leave');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> delete(String classroomId) async {
    try {
      await _dio.delete('/classrooms/$classroomId');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> memberAction({
    required String classroomId,
    required String memberId,
    required String action, // ban|unban|promote|demote|kick
  }) async {
    try {
      await _dio.post('/classrooms/$classroomId/$memberId/$action');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  int nextOffset(int loaded) => loaded;
  static const batchSize = AppConfig.pageSize;
}
