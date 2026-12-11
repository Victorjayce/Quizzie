import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/classroom_analytics.dart';

class ClassroomAnalyticsNotifier
    extends AsyncNotifier<ClassroomAnalyticsModel> {
  ClassroomAnalyticsNotifier(this.classroomId);
  final String classroomId;

  @override
  Future<ClassroomAnalyticsModel> build(){
    return ref.read(analyticsControllerProvider).getClassroomAnalytics(classroomId);
  }

  Future<void> refresh() async {
    final previous = state.value;
    if (previous == null) {
      state = const AsyncLoading();
    }
    state = await AsyncValue.guard(
      () => ref
          .read(analyticsControllerProvider)
          .getClassroomAnalytics(classroomId),
    );
  }

  void upsertStudent(StudentHistoryModel student) {
    final current = state.value;
    if (current == null) return;
    final students = List<StudentHistoryModel>.from(current.students);
    final index = students.indexWhere((item) => item.userId == student.userId);
    if (index == -1) {
      students.insert(0, student);
    } else {
      students[index] = student;
    }
    state = AsyncData(current.copyWith(students: students));
  }

  void upsertHardestQuestion(HardestQuestionModel question) {
    final current = state.value;
    if (current == null) return;
    final questions = List<HardestQuestionModel>.from(current.hardestQuestions);
    final index = questions.indexWhere(
      (item) => item.sourceQuestionId == question.sourceQuestionId,
    );
    if (index == -1) {
      questions.add(question);
    } else {
      questions[index] = question;
    }
    questions.sort((a, b) => a.percentCorrect.compareTo(b.percentCorrect));
    state = AsyncData(current.copyWith(hardestQuestions: questions));
  }
}

final classroomAnalyticsProvider =
    AsyncNotifierProvider.family<
      ClassroomAnalyticsNotifier,
      ClassroomAnalyticsModel,
      String
    >(ClassroomAnalyticsNotifier.new);
