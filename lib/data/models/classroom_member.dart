class ClassroomMemberModel{
  final String classroomId;
  final String userId;
  final String userName;
  final String? pfpUrl;
  final String role;    // Owner | AssistantTutor | Monitor | Student
  final String status;  // Active | Banned
  final DateTime joinedAt;
  final DateTime? restrictedUntil;

  ClassroomMemberModel({
    this.classroomId = '',
    required this.userId,
    required this.userName,
    this.pfpUrl,
    required this.role,
    required this.status,
    required this.joinedAt,
    this.restrictedUntil,
  });

  factory ClassroomMemberModel.fromJson(Map<String, dynamic> j) => ClassroomMemberModel(
        classroomId: j['classroomId'] as String? ?? '',
        userId: j['userId'] as String,
        userName: j['userName'] as String,
        pfpUrl: j['pfpUrl'] as String?,
        role: (j['role'] as String?)?.toLowerCase() ?? 'unknown',
        status: (j['status'] as String?)?.toLowerCase() ?? 'unknown',
        joinedAt: DateTime.parse(j['joinedAt'] as String),
        restrictedUntil: j['restrictedUntil'] == null ? null : DateTime.tryParse(j['restrictedUntil'] as String),
      );
}
