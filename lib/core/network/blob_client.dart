import 'package:dio/dio.dart';

class BlobClient {
  final Dio dio = Dio(BaseOptions(
    // No baseUrl, no auth interceptor.
    validateStatus: (s) => s != null && s < 500,
  ));

  /// Upload to a SAS URL with the required Azure header.
  Future<void> uploadToSas({
    required String uploadUrl,
    required List<int> bytes,
    required String contentType,
  }) async {
    final res = await dio.put(
      uploadUrl,
      data: Stream.fromIterable([bytes]),
      options: Options(headers: {
        'x-ms-blob-type': 'BlockBlob',
        'Content-Type': contentType,
        Headers.contentLengthHeader: bytes.length,
      }),
    );
    if ((res.statusCode ?? 0) >= 300) {
      throw DioException(requestOptions: res.requestOptions, response: res);
    }
  }

  Future<List<int>> downloadSas(String url) async {
    final res = await dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
    return res.data ?? const [];
  }
}