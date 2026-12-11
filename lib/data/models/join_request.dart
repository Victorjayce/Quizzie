class JoinRequestModel{
  final String classroomId;
  final String id;
  final String userId;
  final String userName;
  final String? pfpUrl;
  final String? globalRole;
  final DateTime requestedAt;

  JoinRequestModel({
    this.classroomId = '',
    required this.id,
    required this.userId,
    required this.userName,
    this.pfpUrl,
    this.globalRole,
    required this.requestedAt,
  });

  factory JoinRequestModel.fromJson(Map<String, dynamic> j) => JoinRequestModel(
        classroomId: j['classroomId'] as String? ?? '',
        id: j['id'] as String,
        userId: j['userId'] as String,
        userName: j['userName'] as String,
        pfpUrl: j['pfpUrl'] as String?,
        globalRole: j['globalRole'] as String?,
        requestedAt: DateTime.parse(j['requestedAt'] as String),
      );
}
