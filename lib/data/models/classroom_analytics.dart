class ClassroomAnalyticsModel {
  final String classroomId;
  final int totalEndedQuizzes;
  final int totalActiveStudents;
  final List<StudentHistoryModel> students;
  final List<HardestQuestionModel> hardestQuestions;

  const ClassroomAnalyticsModel({
    required this.classroomId,
    required this.totalEndedQuizzes,
    required this.totalActiveStudents,
    required this.students,
    required this.hardestQuestions,
  });

  factory ClassroomAnalyticsModel.fromJson(Map<String, dynamic> json) =>
      ClassroomAnalyticsModel(
        classroomId: json['classroomId'] as String,
        totalEndedQuizzes: (json['totalEndedQuizzes'] as num).toInt(),
        totalActiveStudents: (json['totalActiveStudents'] as num).toInt(),
        students: (json['students'] as List<dynamic>? ?? const [])
            .map((e) => StudentHistoryModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        hardestQuestions: (json['hardestQuestions'] as List<dynamic>? ?? const [])
            .map((e) => HardestQuestionModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  ClassroomAnalyticsModel copyWith({
    List<StudentHistoryModel>? students,
    List<HardestQuestionModel>? hardestQuestions,
  }) => ClassroomAnalyticsModel(
    classroomId: classroomId,
    totalEndedQuizzes: totalEndedQuizzes,
    totalActiveStudents: totalActiveStudents,
    students: students ?? this.students,
    hardestQuestions: hardestQuestions ?? this.hardestQuestions,
  );
}

class StudentHistoryModel {
  final String userId;
  final String userName;
  final String? pfpUrl;
  final int quizzesTaken;
  final int? averagePercent;
  final int? bestPercent;
  final int? worstPercent;
  final List<QuizAttemptModel> attempts;

  const StudentHistoryModel({
    required this.userId,
    required this.userName,
    this.pfpUrl,
    required this.quizzesTaken,
    this.averagePercent,
    this.bestPercent,
    this.worstPercent,
    this.attempts = const [],
  });

  factory StudentHistoryModel.fromJson(Map<String, dynamic> json) => StudentHistoryModel(
    userId: json['userId'] as String,
    userName: json['userName'] as String,
    pfpUrl: json['pfpUrl'] as String?,
    quizzesTaken: (json['quizzesTaken'] as num).toInt(),
    averagePercent: (json['averagePercent'] as num?)?.toInt(),
    bestPercent: (json['bestPercent'] as num?)?.toInt(),
    worstPercent: (json['worstPercent'] as num?)?.toInt(),
    attempts: (json['attempts'] as List<dynamic>? ?? const [])
        .map((e) => QuizAttemptModel.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

class QuizAttemptModel {
  final String quizId;
  final String quizTitle;
  final String quizType;
  final DateTime? endedAt;
  final int score;
  final int total;
  final int percent;

  const QuizAttemptModel({
    required this.quizId,
    required this.quizTitle,
    required this.quizType,
    this.endedAt,
    required this.score,
    required this.total,
    required this.percent,
  });

  factory QuizAttemptModel.fromJson(Map<String, dynamic> json) => QuizAttemptModel(
    quizId: json['quizId'] as String,
    quizTitle: json['quizTitle'] as String,
    quizType: switch (json['quizType']) {
      0 => 'Standard',
      1 => 'Mini',
      final value => value?.toString() ?? 'Unknown',
    },
    endedAt: json['endedAt'] == null ? null : DateTime.parse(json['endedAt'] as String),
    score: (json['score'] as num).toInt(),
    total: (json['total'] as num).toInt(),
    percent: (json['percent'] as num).toInt(),
  );
}

class HardestQuestionModel {
  final String sourceQuestionId;
  final String questionText;
  final int timesShown;
  final int timesAnswered;
  final int timesCorrect;
  final double percentCorrect;
  final List<String> appearedInQuizIds;

  const HardestQuestionModel({
    required this.sourceQuestionId,
    required this.questionText,
    required this.timesShown,
    required this.timesAnswered,
    required this.timesCorrect,
    required this.percentCorrect,
    this.appearedInQuizIds = const [],
  });

  factory HardestQuestionModel.fromJson(Map<String, dynamic> json) => HardestQuestionModel(
    sourceQuestionId: json['sourceQuestionId'] as String,
    questionText: json['questionText'] as String,
    timesShown: (json['timesShown'] as num).toInt(),
    timesAnswered: (json['timesAnswered'] as num).toInt(),
    timesCorrect: (json['timesCorrect'] as num).toInt(),
    percentCorrect: (json['percentCorrect'] as num).toDouble(),
    appearedInQuizIds: (json['appearedInQuizIds'] as List<dynamic>? ?? const []).cast<String>(),
  );
}
