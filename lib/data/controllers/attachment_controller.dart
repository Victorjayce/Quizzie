// lib/data/controllers/attachment_controller.dart
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/blob_client.dart';
import '../models/announcement.dart';

class AttachmentController {
  final Dio _dio;
  final BlobClient _blob;

  AttachmentController({required this._dio, required this._blob});

  Future<List<Map<String, dynamic>>> requestUploadUrls({
    required String classroomId,
    required String announcementId,
    required List<Map<String, dynamic>> files,
  }) async {
    try {
      final res = await _dio.post(
        '/classrooms/$classroomId/announcements/$announcementId/attachments/upload-urls',
        data: {'files': files},
      );
      return (res.data as List).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<AnnouncementModel> completeAttachments({
    required String classroomId,
    required String announcementId,
    required List<Map<String, dynamic>> files,
  }) async {
    try {
      final res = await _dio.post(
        '/classrooms/$classroomId/announcements/$announcementId/attachments/complete',
        data: {'files': files},
      );
      return AnnouncementModel.fromJson(
        res.data as Map<String, dynamic>,
        classroomId: classroomId,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<AttachmentModel>> listClassroomAttachments(
    String classroomId, {
    int fetched = 0,
  }) async {
    try {
      final res = await _dio.get(
        '/classrooms/$classroomId/attachments',
        queryParameters: {'fetched': fetched},
      );
      return (res.data as List)
          .cast<Map<String, dynamic>>()
          .map((j) => AttachmentModel.fromJson(j))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<String> getDownloadUrl({
    required String classroomId,
    required String attachmentId,
  }) async {
    try {
      final res = await _dio.get(
        '/classrooms/$classroomId/attachments/$attachmentId/download-url',
      );
      return res.data['url'] as String;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<String> downloadFileToLocal({
    required String url,
    required String attachmentId,
    required String fileName,
    void Function(int, int)? onProgress,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final attachmentDir = Directory(p.join(dir.path, 'attachments'));
    if (!await attachmentDir.exists()) {
      await attachmentDir.create(recursive: true);
    }

    final ext = p.extension(fileName);
    final finalPath = p.join(attachmentDir.path, '$attachmentId$ext');
    final partPath = '$finalPath.part';

    try {
      await _blob.dio.download(
        url,
        partPath,
        onReceiveProgress: onProgress,
        options: Options(receiveTimeout: const Duration(minutes: 2)),
      );

      final partFile = File(partPath);
      final finalFile = File(finalPath);
      if (await finalFile.exists()) await finalFile.delete();
      await partFile.rename(finalPath);

      return finalPath;
    } catch (e) {
      final partFile = File(partPath);
      if (await partFile.exists()) await partFile.delete();
      rethrow;
    }
  }
}
