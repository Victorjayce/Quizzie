import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../app/providers.dart';
import '../data/models/quiz.dart';
import '../core/network/api_exception.dart';

class QuizResultsScreen extends ConsumerWidget {
  const QuizResultsScreen({
    super.key,
    required this.classroomId,
    required this.quiz,
    required this.staff,
    this.allResults = false,
    this.currentUserId,
  });
  final String classroomId;
  final QuizModel quiz;
  final bool staff;
  final bool allResults;
  final String? currentUserId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final future = ref.watch(
      _quizResultsProvider((
        classroomId,
        quiz.id,
        quiz.isMini,
        staff,
        allResults,
      )),
    );
    return Scaffold(
      backgroundColor: AppColor.background(context),
      appBar: AppBar(
        backgroundColor: AppColor.background(context),
        title: const Text('Quiz results'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: future.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _resultsMessage(
          context,
          !staff &&
                  !quiz.isMini &&
                  e is ApiException &&
                  e.kind == ApiErrorKind.conflict
              ? 'Results are being reviewed'
              : 'Results are unavailable',
          !staff &&
                  !quiz.isMini &&
                  e is ApiException &&
                  e.kind == ApiErrorKind.conflict
              ? Icons.hourglass_top_rounded
              : Icons.lock_outline,
          subtitle:
              !staff &&
                  !quiz.isMini &&
                  e is ApiException &&
                  e.kind == ApiErrorKind.conflict
              ? 'Your results will appear here when your teacher publishes them.'
              : e.toString(),
        ),
        data: (r) {
          if (!r.resultsPublished && !staff && !allResults) {
            return _resultsMessage(
              context,
              'Results are being reviewed',
              Icons.hourglass_top_rounded,
              subtitle: 'Your results will appear here when your teacher publishes them.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
            children: [
              Text(
                r.title,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColor.foreground(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${quiz.isMini ? 'Mini' : 'Standard'} quiz',
                style: TextStyle(color: AppColor.textSecondary(context)),
              ),
              const SizedBox(height: 16),
              if (staff || allResults) ...[
                _summary(context, r),
                const SizedBox(height: 12),
                _section(
                  context,
                  'Participant results',
                  r.participants.isEmpty
                      ? 'No participants yet'
                      : '${r.participants.length} students',
                ),
                ...r.participants.map(
                  (p) => _row(
                    context,
                    p.userId == currentUserId ? '${p.name} (You)' : p.name,
                    '${p.score}/${p.total} · ${p.percent.toStringAsFixed(0)}%',
                  ),
                ),
                _section(
                  context,
                  'Question analysis',
                  'Class accuracy for each question',
                ),
                ...r.questions.asMap().entries.map(
                  (e) => _row(
                    context,
                    '${e.key + 1}. ${e.value.text}',
                    '${e.value.percentCorrect.toStringAsFixed(0)}% correct · ${e.value.correctCount}/${e.value.answeredCount} answered',
                  ),
                ),
              ] else ...[
                _row(
                  context,
                  'Your score',
                  '${r.participants.first.score}/${r.participants.first.total} · ${r.participants.first.percent.toStringAsFixed(0)}%',
                ),
                _section(
                  context,
                  'Your answers',
                  'Correct answers and your selections',
                ),
                ...r.review.asMap().entries.map(
                  (e) => _row(
                    context,
                    '${e.key + 1}. ${e.value.text}',
                    e.value.selectedIndex == null
                        ? 'Not answered'
                        : e.value.isCorrect
                        ? 'Correct'
                        : 'Incorrect',
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _summary(BuildContext c, QuizResultsModel r) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColor.primaryLight(c),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Wrap(
      spacing: 22,
      runSpacing: 12,
      children: [
        _stat(c, 'Participants', '${r.participantCount}'),
        _stat(
          c,
          'Average',
          '${r.averageScore.toStringAsFixed(1)}/${r.questionCount}',
        ),
        _stat(c, 'Class average', '${r.averagePercent.toStringAsFixed(0)}%'),
        _stat(c, 'Score range', '${r.lowestScore}–${r.highestScore}'),
      ],
    ),
  );
  Widget _stat(BuildContext c, String a, String b) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(a, style: TextStyle(fontSize: 11, color: AppColor.textSecondary(c))),
      Text(
        b,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: AppColor.foreground(c),
        ),
      ),
    ],
  );
  Widget _section(BuildContext c, String title, String subtitle) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColor.foreground(c),
          ),
        ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: AppColor.textSecondary(c)),
          ),
      ],
    ),
  );
  Widget _row(BuildContext c, String title, String trailing) => Card(
    color: AppColor.cardBackground(c),
    elevation: 0,
    child: ListTile(
      title: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 14, color: AppColor.foreground(c)),
      ),
      trailing: Text(
        trailing,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColor.primary(c),
        ),
      ),
    ),
  );
}

Widget _resultsMessage(
  BuildContext context,
  String title,
  IconData icon, {
  String? subtitle,
}) => Center(
  child: Padding(
    padding: const EdgeInsets.all(28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 44, color: AppColor.primary(context)),
        const SizedBox(height: 14),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColor.foreground(context),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColor.textSecondary(context)),
          ),
        ],
      ],
    ),
  ),
);

final _quizResultsProvider =
    FutureProvider.family<QuizResultsModel, (String, String, bool, bool, bool)>(
      (ref, p) => ref
          .watch(quizControllerProvider)
          .results(p.$1, p.$2, mini: p.$3, staff: p.$4, allResults: p.$5),
    );
