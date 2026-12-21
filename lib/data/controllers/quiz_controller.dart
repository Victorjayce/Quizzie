import 'package:dio/dio.dart';

import '../models/quiz.dart';
import '../../core/network/api_exception.dart';

class QuizController {
  final Dio _dio;
  QuizController({required this._dio});

  String _prefix(bool mini) => mini ? 'mini-quizzes' : 'quizzes';

  Future<List<QuizModel>> list(String classroomId, {int fetched = 0}) async {
    try {
      final r = await _dio.get(
        '/classrooms/$classroomId/quizzes',
        queryParameters: {'fetched': fetched},
      );
      final body = r.data;
      final rows = body is List
          ? body
          : (body is Map
                ? (body['data'] ?? body['value'] ?? body['items'] ?? [])
                : []);
      return (rows as List)
          .whereType<Map<String, dynamic>>()
          .map(QuizModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuizModel> create({
    required String classroomId,
    required String title,
    required int timeLimitSeconds,
    required DateTime? scheduledAt,
    required bool mini,
  }) async {
    try {
      final r = await _dio.post(
        '/classrooms/$classroomId/${_prefix(mini)}',
        data: {
          'title': title,
          'timeLimitSeconds': timeLimitSeconds,
          'scheduledAt': scheduledAt?.toUtc().toIso8601String(),
        },
      );
      return QuizModel.fromJson(Map<String, dynamic>.from(r.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuizModel> update({
    required String classroomId,
    required String quizId,
    required String title,
    required int timeLimitSeconds,
    required DateTime scheduledAt,
    required bool mini,
  }) async {
    try {
      final r = await _dio.put(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId',
        data: {
          'title': title,
          'timeLimitSeconds': timeLimitSeconds,
          'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        },
      );
      return QuizModel.fromJson(Map<String, dynamic>.from(r.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuizDetailModel> getDetail({
    required String classroomId,
    required String quizId,
    required bool mini,
  }) async {
    try {
      final r = await _dio.get(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId',
      );
      return QuizDetailModel.fromJson(Map<String, dynamic>.from(r.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<DrawnQuestionModel>> draw({
    required String classroomId,
    required String quizId,
    required List<String> topicIds,
    int? count,
    required bool mini,
  }) async {
    try {
      final r = await _dio.post(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId/draw',
        data: {'topicIds': topicIds, 'count': ?count},
      );
      final body = r.data;
      final rows = body is List
          ? body
          : (body is Map ? (body['data'] ?? body['value'] ?? []) : []);
      return (rows as List)
          .whereType<Map>()
          .map((m) => DrawnQuestionModel.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuizDetailModel> saveQuestions({
    required String classroomId,
    required String quizId,
    required List<String> questionIds,
    required bool mini,
  }) async {
    try {
      final r = await _dio.put(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId/questions',
        data: {'questionIds': questionIds},
      );
      return QuizDetailModel.fromJson(Map<String, dynamic>.from(r.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> cancel({
    required String classroomId,
    required String quizId,
    required bool mini,
  }) async {
    try {
      await _dio.post(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId/end',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<({String classroomId, QuizModel quiz})?> ongoing() async {
    try {
      final r = await _dio.get('/quizzes/ongoing');
      final body = Map<String, dynamic>.from(r.data as Map);
      return (
        classroomId: body['classroomId'] as String,
        quiz: QuizModel.fromJson(Map<String, dynamic>.from(body['quiz'] as Map)),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDio(e);
    }
  }

  Future<int> drawMini(String classroomId, String quizId, List<String> topics, int count) async {
    try {
      final r = await _dio.post('/classrooms/$classroomId/mini-quizzes/$quizId/draw',
          data: {'topicIds': topics, 'count': count});
      return (r.data['count'] as num).toInt();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> join(
    String classroomId,
    String quizId, {
    required bool mini,
  }) async {
    try {
      await _dio.post('/classrooms/$classroomId/${_prefix(mini)}/$quizId/join');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuizSessionState> state(
    String classroomId,
    String quizId, {
    required bool mini,
  }) async {
    try {
      final r = await _dio.get(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId/state',
      );
      return QuizSessionState.fromJson(
        Map<String, dynamic>.from(r.data as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuizSessionState> answer(
    String classroomId,
    String quizId, {
    required bool mini,
    required String questionId,
    required int selectedIndex,
  }) async {
    try {
      final r = await _dio.post(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId/answers',
        data: {'quizQuestionId': questionId, 'selectedIndex': selectedIndex},
      );
      return QuizSessionState.fromJson(
        Map<String, dynamic>.from(r.data as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> start(
    String classroomId,
    String quizId, {
    required bool mini,
  }) async {
    try {
      await _dio.post(
        '/classrooms/$classroomId/${_prefix(mini)}/$quizId/start',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> flags(String classroomId, String quizId) async {
    try {
      final r = await _dio.get(
        '/classrooms/$classroomId/quizzes/$quizId/results/flags',
      );
      return Map<String, dynamic>.from(r.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> resolveFlag(
    String classroomId,
    String quizId,
    String answerId, {
    required bool accept,
  }) async {
    try {
      await _dio.post(
        '/classrooms/$classroomId/quizzes/$quizId/results/flags/$answerId/${accept ? 'accept' : 'reject'}',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> publish(String classroomId, String quizId) async {
    try {
      await _dio.post(
        '/classrooms/$classroomId/quizzes/$quizId/results/publish',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<QuizResultsModel> results(
    String classroomId,
    String quizId, {
    required bool mini,
    required bool staff,
    bool allResults = false,
  }) async {
    try {
      final path =
          '/classrooms/$classroomId/${_prefix(mini)}/$quizId/results${staff || allResults ? '' : '/me'}';
      final r = await _dio.get(path);
      if (!staff && !allResults) {
        final j = r.data as Map<String, dynamic>;
        return QuizResultsModel(
          title: j['title'] as String? ?? 'Your result',
          participantCount: 0,
          questionCount: (j['total'] as num?)?.toInt() ?? 0,
          highestScore: 0,
          lowestScore: 0,
          averageScore: 0,
          averagePercent: 0,
          participants: [
            QuizParticipantResult(
              'Your score',
              (j['score'] as num?)?.toInt() ?? 0,
              (j['total'] as num?)?.toInt() ?? 0,
              (j['percent'] as num?)?.toDouble() ?? 0,
            ),
          ],
          questions: [],
          resultsPublished: true,
          review: ((j['review'] as List?) ?? [])
              .whereType<Map<String, dynamic>>()
              .map(QuizAnswerReview.fromJson)
              .toList(),
        );
      }
      return QuizResultsModel.fromJson(r.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
