import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_dialog.dart';
import '../../data/models/classroom_analytics.dart';
import 'analytics_notifier.dart';

/// Temporary, frontend-only analytics data editor. Remove this file and its
/// call sites once real quiz workflows provide representative analytics.
class AnalyticsMockDataActions {
  static Future<void> add(
    BuildContext context,
    WidgetRef ref,
    String classroomId,
  ) async {
    final kind = await AppDialog.show<String>(
      context: context,
      title: 'Add sample analytics',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _choice(context, 'Student history', 'student'),
          const SizedBox(height: 8),
          _choice(context, 'Hardest question', 'question'),
        ],
      ),
      confirmText: 'Close',
      onConfirm: () async => null,
    );
    if (!context.mounted || kind == null) return;
    if (kind == 'student') {
      await _editStudent(context, ref, classroomId, null);
    } else {
      await _editQuestion(context, ref, classroomId, null);
    }
  }

  static Widget _choice(BuildContext context, String title, String value) =>
      Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).pop(value),
        ),
      );

  static Future<void> editStudent(
    BuildContext context,
    WidgetRef ref,
    String classroomId,
    StudentHistoryModel student,
  ) => _editStudent(context, ref, classroomId, student);

  static Future<void> _editStudent(
    BuildContext context,
    WidgetRef ref,
    String classroomId,
    StudentHistoryModel? student,
  ) async {
    final userId = TextEditingController(
      text: student?.userId ?? 'sample-student',
    );
    final name = TextEditingController(
      text: student?.userName ?? 'Sample Student',
    );
    final photo = TextEditingController(text: student?.pfpUrl ?? '');
    final taken = TextEditingController(text: '${student?.quizzesTaken ?? 3}');
    final average = TextEditingController(
      text: '${student?.averagePercent ?? 72}',
    );
    final best = TextEditingController(text: '${student?.bestPercent ?? 90}');
    final worst = TextEditingController(text: '${student?.worstPercent ?? 55}');
    final key = GlobalKey<FormState>();
    try {
      await AppDialog.show<void>(
        context: context,
        title: student == null ? 'Add student history' : 'Edit student history',
        confirmText: 'Save sample',
        formKey: key,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field('User ID', userId),
            _field('Name', name),
            _field('Photo URL (optional)', photo, requiredField: false),
            _field('Quizzes taken', taken),
            _field('Average %', average),
            _field('Best %', best),
            _field('Worst %', worst),
          ],
        ),
        onConfirm: () async {
          ref
              .read(classroomAnalyticsProvider(classroomId).notifier)
              .upsertStudent(
                StudentHistoryModel(
                  userId: userId.text.trim(),
                  userName: name.text.trim(),
                  pfpUrl: photo.text.trim().isEmpty ? null : photo.text.trim(),
                  quizzesTaken: _int(taken),
                  averagePercent: _int(average),
                  bestPercent: _int(best),
                  worstPercent: _int(worst),
                  attempts: student?.attempts.isNotEmpty == true
                      ? student!.attempts
                      : [
                          QuizAttemptModel(
                            quizId: 'sample-quiz',
                            quizTitle: 'Sample quiz',
                            quizType: 'Standard',
                            endedAt: DateTime.now(),
                            score: 8,
                            total: 10,
                            percent: 80,
                          ),
                        ],
                ),
              );
          return;
        },
      );
    } finally {
      // AppDialog uses a 350 ms reverse transition. Its route can still build
      // the TextFormFields briefly after show() completes, so defer disposing
      // their controllers until that transition has finished.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      userId.dispose();
      name.dispose();
      photo.dispose();
      taken.dispose();
      average.dispose();
      best.dispose();
      worst.dispose();
    }
  }

  static Future<void> editQuestion(
    BuildContext context,
    WidgetRef ref,
    String classroomId,
    HardestQuestionModel question,
  ) => _editQuestion(context, ref, classroomId, question);

  static Future<void> _editQuestion(
    BuildContext context,
    WidgetRef ref,
    String classroomId,
    HardestQuestionModel? question,
  ) async {
    final id = TextEditingController(
      text: question?.sourceQuestionId ?? 'sample-question',
    );
    final text = TextEditingController(
      text: question?.questionText ?? 'Sample question text',
    );
    final shown = TextEditingController(text: '${question?.timesShown ?? 20}');
    final answered = TextEditingController(
      text: '${question?.timesAnswered ?? 18}',
    );
    final correct = TextEditingController(
      text: '${question?.timesCorrect ?? 7}',
    );
    final quizzes = TextEditingController(
      text: question?.appearedInQuizIds.join(', ') ?? 'sample-quiz',
    );
    final key = GlobalKey<FormState>();
    try {
      await AppDialog.show<void>(
        context: context,
        title: question == null
            ? 'Add hardest question'
            : 'Edit hardest question',
        confirmText: 'Save sample',
        formKey: key,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field('Source question ID', id),
            _field('Question text', text),
            _field('Times shown', shown),
            _field('Times answered', answered),
            _field('Times correct', correct),
            _field(
              'Appeared in quiz IDs (comma separated)',
              quizzes,
              requiredField: false,
            ),
          ],
        ),
        onConfirm: () async {
          final answerCount = _int(answered);
          final correctCount = _int(correct);
          ref
              .read(classroomAnalyticsProvider(classroomId).notifier)
              .upsertHardestQuestion(
                HardestQuestionModel(
                  sourceQuestionId: id.text.trim(),
                  questionText: text.text.trim(),
                  timesShown: _int(shown),
                  timesAnswered: answerCount,
                  timesCorrect: correctCount,
                  percentCorrect: answerCount == 0
                      ? 0
                      : correctCount * 100 / answerCount,
                  appearedInQuizIds: quizzes.text
                      .split(',')
                      .map((v) => v.trim())
                      .where((v) => v.isNotEmpty)
                      .toList(),
                ),
              );
          return;
        },
      );
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      id.dispose();
      text.dispose();
      shown.dispose();
      answered.dispose();
      correct.dispose();
      quizzes.dispose();
    }
  }

  static int _int(TextEditingController controller) =>
      int.tryParse(controller.text.trim()) ?? 0;

  static Widget _field(
    String label,
    TextEditingController controller, {
    bool requiredField = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppDialogField(
      label: label,
      controller: controller,
      validator: (value) {
        if (!requiredField && (value == null || value.trim().isEmpty)) {
          return null;
        }
        if (value == null || value.trim().isEmpty) return 'Required';
        if ({
              'Quizzes taken',
              'Average %',
              'Best %',
              'Worst %',
              'Times shown',
              'Times answered',
              'Times correct',
            }.contains(label) &&
            int.tryParse(value.trim()) == null) {
          return 'Enter a whole number';
        }
        return null;
      },
    ),
  );
}
