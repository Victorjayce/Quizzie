class ClassroomModel {
  final String id;
  final String name;
  final String? imageUrl;
  final String? joinCode;
  final String ownerId;
  final String ownerName;
  final int memberCount;
  final DateTime createdAt;
  final bool hasUnread;
  final bool hasNewQuiz;
  final bool hasPendingRequests;
  final String? quizActivity;

  const ClassroomModel({
    required this.id,
    required this.name,
    this.imageUrl,
    this.joinCode,
    required this.ownerId,
    required this.ownerName,
    required this.memberCount,
    required this.createdAt,
    this.hasUnread = false,
    this.hasNewQuiz = false,
    this.hasPendingRequests = false,
    this.quizActivity,
  });

  factory ClassroomModel.fromJson(Map<String, dynamic> j) => ClassroomModel(
    id: j['id'] as String,
    name: j['name'] as String,
    imageUrl: j['imageUrl'] as String?,
    joinCode: j['joinCode'] as String?,
    ownerId: j['ownerId'] as String,
    ownerName: j['ownerName'] as String,
    memberCount: j['memberCount'] as int? ?? 0,
    createdAt: DateTime.parse(j['createdAt'] as String),
    hasUnread: j['hasUnread'] as bool? ?? false,
    hasNewQuiz: j['hasNewQuiz'] as bool? ?? false,
    hasPendingRequests: j['hasPendingRequests'] as bool? ?? false,
    quizActivity: j['quizActivity'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imageUrl': imageUrl,
    'joinCode': joinCode,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'memberCount': memberCount,
    'createdAt': createdAt.toIso8601String(),
    'hasUnread': hasUnread,
    'hasNewQuiz': hasNewQuiz,
    'hasPendingRequests': hasPendingRequests,
    'quizActivity': quizActivity,
  };

  ClassroomModel copyWith({
    String? name,
    String? imageUrl,
    String? joinCode,
    int? memberCount,
    bool? hasUnread,
  }) => ClassroomModel(
    id: id,
    name: name ?? this.name,
    imageUrl: imageUrl ?? this.imageUrl,
    joinCode: joinCode ?? this.joinCode,
    ownerId: ownerId,
    ownerName: ownerName,
    memberCount: memberCount ?? this.memberCount,
    createdAt: createdAt,
    hasUnread: hasUnread ?? this.hasUnread,
    hasNewQuiz: hasNewQuiz,
    hasPendingRequests: hasPendingRequests,
    quizActivity: quizActivity,
  );
}
