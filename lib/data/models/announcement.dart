class AttachmentModel {
  final String id;
  final String fileName;
  final String contentType;
  final int sizeBytes;
  final String kind; // 'Document' | 'Image'
  final String? imageUrl;

  AttachmentModel({
    required this.id,
    required this.fileName,
    required this.contentType,
    required this.sizeBytes,
    required this.kind,
    this.imageUrl,
  });

  factory AttachmentModel.fromJson(Map<String, dynamic> j) => AttachmentModel(
    id: j['id'] as String,
    fileName: j['fileName'] as String,
    contentType: j['contentType'] as String,
    sizeBytes: j['sizeBytes'] as int,
    kind: j['kind'] as String,
    imageUrl: j['imageUrl'] as String?,
  );
}

class AnnouncementModel {
  final String id;
  final String classroomId;
  final String authorId;
  final String authorName;
  final String content;
  final DateTime createdAt;
  final bool isPinned;
  final bool isRead;
  final Map<String, int> reactions;
  final String? myReaction;
  final List<AttachmentModel> attachments;

  AnnouncementModel({
    required this.id,
    required this.classroomId,
    required this.authorId,
    required this.authorName,
    required this.content,
    required this.createdAt,
    required this.isPinned,
    required this.isRead,
    required this.reactions,
    this.myReaction,
    required this.attachments,
  });

  factory AnnouncementModel.fromJson(
    Map<String, dynamic> j, {
    required String classroomId,
  }) {
    return AnnouncementModel(
      id: j['id'] as String,
      classroomId: j['classroomId'] as String? ?? classroomId,
      authorId: j['authorId'] as String,
      authorName: j['authorName'] as String,
      content: j['content'] as String,
      createdAt: DateTime.parse(j['createdAt'] as String),
      isPinned: j['isPinned'] as bool? ?? false,
      isRead: j['isRead'] as bool? ?? false,
      reactions:
          (j['reactions'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v as int),
          ) ??
          {},
      myReaction: j['myReaction'] as String?,
      attachments:
          (j['attachments'] as List?)
              ?.map((e) => AttachmentModel.fromJson(e))
              .toList() ??
          [],
    );
  }

  AnnouncementModel copyWith({
    bool? isPinned,
    bool? isRead,
    Map<String, int>? reactions,
    String? myReaction,
    bool clearMyReaction = false,
    List<AttachmentModel>? attachments,
  }) {
    return AnnouncementModel(
      id: id,
      classroomId: classroomId,
      authorId: authorId,
      authorName: authorName,
      content: content,
      createdAt: createdAt,
      isPinned: isPinned ?? this.isPinned,
      isRead: isRead ?? this.isRead,
      reactions: reactions ?? this.reactions,
      myReaction: clearMyReaction ? null : myReaction ?? this.myReaction,
      attachments: attachments ?? this.attachments,
    );
  }
}
