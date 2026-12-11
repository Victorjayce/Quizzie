class UploadUrlDto {
  final String uploadUrl;   // SAS — DO NOT persist
  final String blobPath;
  final DateTime expiresAt;

  UploadUrlDto({required this.uploadUrl, required this.blobPath, required this.expiresAt});

  factory UploadUrlDto.fromJson(Map<String, dynamic> j) => UploadUrlDto(
        uploadUrl: j['uploadUrl'] as String,
        blobPath: j['blobPath'] as String,
        expiresAt: DateTime.parse(j['expiresAt'] as String),
      );
}