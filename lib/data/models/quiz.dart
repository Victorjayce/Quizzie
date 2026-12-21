class QuizModel {
  final String id, title, status, type;
  final int timeLimitSeconds, questionCount;
  final DateTime scheduledAt;
  const QuizModel({required this.id, required this.title, required this.status, required this.type, required this.timeLimitSeconds, required this.questionCount, required this.scheduledAt});
  factory QuizModel.fromJson(Map<String, dynamic> j) => QuizModel(
    id: j['id'] as String, title: j['title'] as String,
    status: (j['status'] ?? 'Draft').toString(), type: (j['type'] ?? 'Standard').toString(),
    timeLimitSeconds: (j['timeLimitSeconds'] as num?)?.toInt() ?? 0,
    questionCount: (j['questionCount'] as num?)?.toInt() ?? 0,
    scheduledAt: DateTime.tryParse(j['scheduledAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
  );
  bool get isMini => type.toLowerCase() == 'mini';
}

class QuizQuestionPayload {
  final String id, text;
  final int index, total;
  final List<String> options;
  final DateTime endsAt;
  const QuizQuestionPayload({required this.id, required this.text, required this.index, required this.total, required this.options, required this.endsAt});
  factory QuizQuestionPayload.fromJson(Map<String,dynamic> j)=>QuizQuestionPayload(
    id:j['questionId'] as String? ?? '', text:j['text'] as String? ?? '',
    index:(j['index'] as num?)?.toInt() ?? 0, total:(j['total'] as num?)?.toInt() ?? 0,
    options:((j['options'] as List?)??[]).map((e)=>e.toString()).toList(),
    endsAt:DateTime.tryParse(j['endsAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
  );
}

class QuizSessionState {
  final String quizId, status;
  final int questionIndex, questionCount;
  final bool isCompleted, answerAccepted;
  final DateTime? completedAt;
  final QuizQuestionPayload? question;
  final int? selectedIndex;
  final List<({String questionId, int index, int? selectedIndex})> answers;
  const QuizSessionState({required this.quizId, required this.status,
    required this.questionIndex, required this.questionCount,
    required this.isCompleted, required this.answerAccepted,
    this.completedAt, this.question, this.selectedIndex, this.answers = const []});

  factory QuizSessionState.fromJson(Map<String, dynamic> j) {
    final q = j['question'];
    return QuizSessionState(
      quizId: j['quizId'] as String? ?? '',
      status: (j['status'] ?? 'Lobby').toString(),
      questionIndex: (j['questionIndex'] as num?)?.toInt() ?? 0,
      questionCount: (j['questionCount'] as num?)?.toInt() ?? 0,
      isCompleted: j['isCompleted'] as bool? ?? false,
      answerAccepted: j['answerAccepted'] as bool? ?? false,
      completedAt: DateTime.tryParse(j['completedAt'] as String? ?? '')?.toLocal(),
      question: q is Map ? QuizQuestionPayload.fromJson(Map<String, dynamic>.from(q)) : null,
      selectedIndex: (j['selectedIndex'] as num?)?.toInt(),
      answers: ((j['answers'] as List?) ?? []).whereType<Map>().map((a) => (
        questionId: a['questionId'] as String,
        index: (a['index'] as num).toInt(),
        selectedIndex: (a['selectedIndex'] as num?)?.toInt(),
      )).toList(),
    );
  }
}

class QuizResultsModel {
  final String title;
  final int participantCount, questionCount, highestScore, lowestScore;
  final double averageScore, averagePercent;
  final List<QuizParticipantResult> participants;
  final List<QuizQuestionStat> questions;
  final bool resultsPublished;
  final List<QuizAnswerReview> review;
  const QuizResultsModel({required this.title, required this.participantCount, required this.questionCount, required this.highestScore, required this.lowestScore, required this.averageScore, required this.averagePercent, required this.participants, required this.questions, required this.resultsPublished, this.review=const []});
  factory QuizResultsModel.fromJson(Map<String, dynamic> j) {
    final summary = (j['summary'] as Map<String, dynamic>? ?? {});
    return QuizResultsModel(title: j['title'] as String? ?? 'Quiz results', participantCount: (summary['participantCount'] as num?)?.toInt() ?? 0, questionCount: (summary['questionCount'] as num?)?.toInt() ?? 0, highestScore: (summary['highestScore'] as num?)?.toInt() ?? 0, lowestScore: (summary['lowestScore'] as num?)?.toInt() ?? 0, averageScore: (summary['averageScore'] as num?)?.toDouble() ?? 0, averagePercent: (summary['averagePercent'] as num?)?.toDouble() ?? 0, participants: ((j['participants'] as List?) ?? []).whereType<Map<String,dynamic>>().map(QuizParticipantResult.fromJson).toList(), questions: ((j['questions'] as List?) ?? []).whereType<Map<String,dynamic>>().map(QuizQuestionStat.fromJson).toList(), resultsPublished: j['resultsPublished'] as bool? ?? false);
  }
}
class QuizAnswerReview {
  final String text; final int? selectedIndex; final int correctIndex; final bool isCorrect;
  const QuizAnswerReview(this.text,this.selectedIndex,this.correctIndex,this.isCorrect);
  factory QuizAnswerReview.fromJson(Map<String,dynamic> j)=>QuizAnswerReview(j['text'] as String? ?? '',(j['selectedIndex'] as num?)?.toInt(),(j['correctIndex'] as num?)?.toInt() ?? 0,j['isCorrect'] as bool? ?? false);
}
class QuizParticipantResult {
  final String name; final int score,total; final double percent;
  final String? userId;
  const QuizParticipantResult(this.name,this.score,this.total,this.percent,{this.userId});
  factory QuizParticipantResult.fromJson(Map<String,dynamic> j)=>QuizParticipantResult(j['name'] as String? ?? 'Student',(j['score'] as num?)?.toInt() ?? 0,(j['total'] as num?)?.toInt() ?? 0,(j['percent'] as num?)?.toDouble() ?? 0,userId:j['userId'] as String?);
}
class QuizQuestionStat {
  final String text; final double percentCorrect; final int correctCount, answeredCount;
  const QuizQuestionStat(this.text,this.percentCorrect,this.correctCount,this.answeredCount);
  factory QuizQuestionStat.fromJson(Map<String,dynamic> j)=>QuizQuestionStat(j['text'] as String? ?? '',(j['percentCorrect'] as num?)?.toDouble() ?? 0,(j['correctCount'] as num?)?.toInt() ?? 0,(j['answeredCount'] as num?)?.toInt() ?? 0);
}

class QuizDetailModel {
  final QuizModel quiz;
  final List<QuizQuestionModel> questions;
  const QuizDetailModel({required this.quiz, required this.questions});

  factory QuizDetailModel.fromJson(Map<String, dynamic> j) {
    final quiz = QuizModel.fromJson(
      Map<String, dynamic>.from(j['quiz'] as Map),
    );
    final qs = ((j['questions'] as List?) ?? [])
        .whereType<Map>()
        .map((m) => QuizQuestionModel.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    return QuizDetailModel(quiz: quiz, questions: qs);
  }
}

class QuizQuestionModel {
  final String id, text;
  final int orderIndex, correctIndex;
  final List<String> options;
  const QuizQuestionModel({
    required this.id,
    required this.text,
    required this.orderIndex,
    required this.correctIndex,
    required this.options,
  });

  factory QuizQuestionModel.fromJson(Map<String, dynamic> j) =>
      QuizQuestionModel(
        id: j['id'] as String? ?? '',
        text: j['text'] as String? ?? '',
        orderIndex: (j['orderIndex'] as num?)?.toInt() ?? 0,
        correctIndex: (j['correctIndex'] as num?)?.toInt() ?? 0,
        options: ((j['options'] as List?) ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}

class DrawnQuestionModel {
  final String id, text;
  final List<String> options;
  final int correctIndex;
  final String? topicId, topicName;
  const DrawnQuestionModel({
    required this.id,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.topicId,
    this.topicName,
  });

  factory DrawnQuestionModel.fromJson(Map<String, dynamic> j) =>
      DrawnQuestionModel(
        id: j['id'] as String? ?? '',
        text: j['text'] as String? ?? '',
        options: ((j['options'] as List?) ?? [])
            .map((e) => e.toString())
            .toList(),
        correctIndex: (j['correctIndex'] as num?)?.toInt() ?? 0,
        topicId: j['topicId'] as String?,
        topicName: j['topicName'] as String?,
      );
}
