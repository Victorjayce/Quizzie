import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/question.dart';
import '../../data/models/topic.dart';

class QuestionBankState {
  final List<TopicModel> topics;
  final List<QuestionModel> questions;

  const QuestionBankState({required this.topics, required this.questions});

  QuestionBankState copyWith({
    List<TopicModel>? topics,
    List<QuestionModel>? questions,
  }) {
    return QuestionBankState(
      topics: topics ?? this.topics,
      questions: questions ?? this.questions,
    );
  }
}

class QuestionBankNotifier extends AsyncNotifier<QuestionBankState> {
  QuestionBankNotifier(this.classroomId);
  final String classroomId;
  final List<QuestionBankState Function(QuestionBankState)> _pendingRealtime = [];

  @override
  Future<QuestionBankState> build() async {
    return _fetchData();
  }

  Future<QuestionBankState> _fetchData() async {
    final controller = ref.read(questionControllerProvider);
    final results = await Future.wait([
      controller.listTopics(classroomId),
      controller.list(classroomId),
    ]);
    var result = QuestionBankState(
      topics: results[0] as List<TopicModel>,
      questions: _sortQuestions(results[1] as List<QuestionModel>),
    );
    for (final apply in _pendingRealtime) { result = apply(result); }
    _pendingRealtime.clear();
    return result;
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> addTopic(String name) async {
    final created = await ref
        .read(questionControllerProvider)
        .createTopic(classroomId: classroomId, name: name);
    upsertTopic(created);
  }

  Future<void> renameTopic(String id, String name) async {
    final updated = await ref
        .read(questionControllerProvider)
        .renameTopic(classroomId: classroomId, id: id, name: name);
    upsertTopic(updated);
  }

  Future<void> saveQuestion({
    QuestionModel? existing,
    required String text,
    required List<String> options,
    required int correctIndex,
    required String topicId,
  }) async {
    final controller = ref.read(questionControllerProvider);
    if (existing == null) {
      final created = await controller.create(
        classroomId: classroomId,
        text: text,
        options: options,
        correctIndex: correctIndex,
        topicId: topicId,
      );
      upsertQuestion(created);
    } else {
      final updated = await controller.update(
        classroomId: classroomId,
        id: existing.id,
        text: text,
        options: options,
        correctIndex: correctIndex,
        topicId: topicId,
      );
      upsertQuestion(updated);
    }
  }

  Future<void> toggleStatus(QuestionModel question, bool active) async {
    final controller = ref.read(questionControllerProvider);
    if (active) {
      await controller.reactivate(classroomId: classroomId, id: question.id);
    } else {
      await controller.deactivate(classroomId: classroomId, id: question.id);
    }
    setQuestionStatus(question.id, active ? 'active' : 'inactive');
  }

  Future<void> deleteQuestion(QuestionModel question) async {
    await ref.read(questionControllerProvider).deactivate(
      classroomId: classroomId,
      id: question.id,
    );
    setQuestionStatus(question.id, 'inactive');
  }

  bool upsertQuestion(QuestionModel question) {
    final current = state.value;
    if (current == null) {
      _pendingRealtime.add((state) => _upsertQuestionState(state, question));
      return true;
    }
    final inserted = !current.questions.any((q) => q.id == question.id);
    state = AsyncData(_upsertQuestionState(current, question));
    return inserted;
  }

  void removeQuestion(String id) => _mutate((current) {
        final questions = current.questions.where((q) => q.id != id).toList();
        return current.copyWith(
          questions: questions,
          topics: _withTopicCounts(current.topics, questions),
        );
      });

  void setQuestionStatus(String id, String status) => _mutate((current) {
        final questions = current.questions.map((q) => q.id == id ? q.copyWith(status: status) : q).toList();
        return current.copyWith(
          questions: questions,
          topics: _withTopicCounts(current.topics, questions),
        );
      });

  bool upsertTopic(TopicModel topic) {
    final current = state.value;
    if (current == null) {
      _pendingRealtime.add((state) => _upsertTopicState(state, topic));
      return true;
    }
    final inserted = !current.topics.any((t) => t.id == topic.id);
    state = AsyncData(_upsertTopicState(current, topic));
    return inserted;
  }

  void _mutate(QuestionBankState Function(QuestionBankState) update) {
    final current = state.value;
    if (current == null) {
      _pendingRealtime.add(update);
    } else {
      state = AsyncData(update(current));
    }
  }

  QuestionBankState _upsertQuestionState(QuestionBankState state, QuestionModel question) {
    final questions = [...state.questions];
    final index = questions.indexWhere((item) => item.id == question.id);
    if (index < 0) { questions.add(question); } else { questions[index] = question; }
    final sorted = _sortQuestions(questions);
    return state.copyWith(
      questions: sorted,
      topics: _withTopicCounts(state.topics, sorted),
    );
  }

  QuestionBankState _upsertTopicState(QuestionBankState state, TopicModel topic) {
    final topics = [...state.topics];
    final index = topics.indexWhere((item) => item.id == topic.id);
    if (index < 0) { topics.add(topic); } else { topics[index] = topic; }
    topics.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final questions = state.questions.map((q) => q.topicId == topic.id
        ? q.copyWith(topicName: topic.name)
        : q).toList();
    return QuestionBankState(topics: topics, questions: questions);
  }

  List<QuestionModel> _sortQuestions(List<QuestionModel> questions) => [...questions]
    ..sort((a, b) {
      final status = (a.status == 'active' ? 0 : 1).compareTo(b.status == 'active' ? 0 : 1);
      return status != 0 ? status : b.createdAt.compareTo(a.createdAt);
    });

  List<TopicModel> _withTopicCounts(List<TopicModel> topics, List<QuestionModel> questions) {
    final before = state.value?.questions ?? const <QuestionModel>[];
    final delta = <String, int>{};
    for (final q in before.where((q) => q.status == 'active' && q.topicId != null)) {
      delta.update(q.topicId!, (v) => v - 1, ifAbsent: () => -1);
    }
    for (final q in questions.where((q) => q.status == 'active' && q.topicId != null)) {
      delta.update(q.topicId!, (v) => v + 1, ifAbsent: () => 1);
    }
    return topics.map((t) => t.copyWith(
      activeQuestionCount: (t.activeQuestionCount + (delta[t.id] ?? 0)).clamp(0, 1 << 30).toInt(),
    )).toList();
  }
}

final questionBankProvider =
    AsyncNotifierProvider.family<
      QuestionBankNotifier,
      QuestionBankState,
      String
    >(QuestionBankNotifier.new);
