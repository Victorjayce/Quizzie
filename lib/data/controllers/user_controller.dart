import 'package:dio/dio.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/blob_client.dart';
import '../dto/upload_url_dto.dart';
import '../models/user_profile.dart';

class UserController {
  final Dio _dio;
  final BlobClient _blob;

  UserController({required this._dio, required this._blob});

  Future<UserProfileModel> getMe() async {
    try {
      final res = await _dio.get('/User');
      return UserProfileModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserProfileModel> changeUsername(String newUsername) async {
    try {
      final res = await _dio.patch('/User/username', data: {'newUsername': newUsername});
      return UserProfileModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.patch('/User/password', data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Step 1 of three: get a SAS URL + blobPath for the image.
  Future<UploadUrlDto> requestPfpUpload({
    required String contentType,
    required int sizeBytes,
  }) async {
    try {
      final res = await _dio.post('/User/pfp/upload-url', data: {
        'contentType': contentType,
        'sizeBytes': sizeBytes,
      });
      return UploadUrlDto.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Step 3 of three: link the uploaded blob to the user, returns updated profile.
  Future<UserProfileModel> setPfp(String blobPath) async {
    try {
      final res = await _dio.put('/User/pfp', data: {'blobPath': blobPath});
      return UserProfileModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deletePfp() async {
    try {
      await _dio.delete('/User/pfp');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Orchestrator: request URL → PUT to SAS → confirm. Returns updated user.
  /// If the SAS PUT fails, setPfp is never called and no dangling link is made.
  Future<UserProfileModel> uploadPfp({
    required List<int> bytes,
    required String contentType,
  }) async {
    final upload = await requestPfpUpload(
      contentType: contentType,
      sizeBytes: bytes.length,
    );
    await _blob.uploadToSas(
      uploadUrl: upload.uploadUrl,
      bytes: bytes,
      contentType: contentType,
    );
    return setPfp(upload.blobPath);
  }
}