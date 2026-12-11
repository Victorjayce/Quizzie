class QuestionModel{
  final String id;
  final String? classroomId; // route parent
  final String authorId;
  final String text;
  final List<String> options;
  final int correctIndex;
  final String status;   // lowercase to keep tolerant
  final String? topicId;
  final String? topicName;
  final DateTime createdAt;

  QuestionModel({
    required this.id,
    this.classroomId,
    required this.authorId,
    required this.text,
    required this.options,
    required this.correctIndex,
    required this.status,
    this.topicId,
    this.topicName,
    required this.createdAt,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> j, {String? classroomId}) => QuestionModel(
        id: j['id'] as String,
        classroomId: classroomId,
        authorId: j['authorId'] as String,
        text: j['text'] as String,
        options: (j['options'] as List).cast<String>(),
        correctIndex: j['correctIndex'] as int,
        status: (j['status'] as String?)?.toLowerCase() ?? 'unknown',
        topicId: j['topicId'] as String?,
        topicName: j['topicName'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );

  QuestionModel copyWith({String? status, String? topicId, String? topicName}) => QuestionModel(
        id: id,
        classroomId: classroomId,
        authorId: authorId,
        text: text,
        options: options,
        correctIndex: correctIndex,
        status: status ?? this.status,
        topicId: topicId ?? this.topicId,
        topicName: topicName ?? this.topicName,
        createdAt: createdAt,
      );
}
