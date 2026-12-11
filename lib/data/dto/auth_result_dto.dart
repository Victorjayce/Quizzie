class AuthResultDto {
  final String token;
  final String refreshToken;
  final DateTime expiresIn;

  AuthResultDto({required this.token, required this.refreshToken, required this.expiresIn});

  factory AuthResultDto.fromJson(Map<String, dynamic> j) => AuthResultDto(
        token: j['token'] as String,
        refreshToken: j['refreshToken'] as String,
        expiresIn: DateTime.parse(j['expiresIn'] as String),
      );
}