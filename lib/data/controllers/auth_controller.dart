import 'package:dio/dio.dart';

import '../../core/network/api_exception.dart';
import '../../core/storage/token_store.dart';
import '../dto/auth_result_dto.dart';

class AuthController {
  final Dio _dio;
  final TokenStore _tokens;

  AuthController({required this._dio, required this._tokens});

  Future<AuthResultDto> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post(
        '/Auth/login',
        data: {'email': email, 'password': password},
      );
      final dto = AuthResultDto.fromJson(res.data as Map<String, dynamic>);
      await _tokens.save(
        access: dto.token,
        refresh: dto.refreshToken,
        expiresAt: dto.expiresIn,
      );
      return dto;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> register({
    required String userName,
    required String email,
    required String password,
    required String userRole,
  }) async {
    try {
      await _dio.post(
        '/Auth/signup',
        data: {
          'userName': userName,
          'email': email,
          'password': password,
          'userRole': userRole,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> logout() async {
    final refresh = await _tokens.refreshToken;
    try {
      if (refresh != null) {
        await _dio.post('/Auth/logout/$refresh');
      }
    } on DioException {
      // best-effort: continue clearing
    } finally {
      await _tokens.clear();
    }
  }
}
