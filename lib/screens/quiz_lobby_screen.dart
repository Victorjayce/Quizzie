import '../core/widgets/quizzie_bg.dart';
import '../app/app_elevation.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../app/providers.dart';
import '../core/network/api_exception.dart';
import '../core/realtime/quiz_hub_client.dart';
import '../core/widgets/app_notification.dart';
import '../core/widgets/app_dialog.dart';
import '../data/models/quiz.dart';

final _quizDetailProvider =
    FutureProvider.family<QuizDetailModel, (String, QuizModel)>(
      (ref, p) => ref
          .watch(quizControllerProvider)
          .getDetail(classroomId: p.$1, quizId: p.$2.id, mini: p.$2.isMini),
    );

class QuizLobbyScreen extends ConsumerStatefulWidget {
  const QuizLobbyScreen({
    super.key,
    required this.classroomId,
    required this.quiz,
    required this.staff,
  });
  final String classroomId;
  final QuizModel quiz;
  final bool staff;
  @override
  ConsumerState<QuizLobbyScreen> createState() => _QuizLobbyScreenState();
}

class _QuizLobbyScreenState extends ConsumerState<QuizLobbyScreen> {
  String _state = 'Connecting to quiz lobby…';
  bool _busy = true;
  bool _started = false;
  bool _starting = false;
  bool _transitioning = false;
  String? _progress;

  // Captured while mounted so dispose() never touches `ref`.
  QuizHubClient? _hub;

  @override
  void initState() {
    super.initState();
    _started = widget.staff && widget.quiz.status.toLowerCase() == 'live';
    WidgetsBinding.instance.addPostFrameCallback((_) => _enter());
  }

  Future<void> _enter() async {
    // The post-frame callback can still fire on an already-unmounted widget.
    if (!mounted) return;

    final hub = ref.read(quizHubClientProvider);
    _hub = hub;

    hub.on('QuizStarted', (_) => _startedEvent());
    hub.on('MiniQuizStarted', (_) => _startedEvent());
    hub.on('QuizEnded', (_) => _ended());
    hub.on('AnswerProgress', (args) {
      if (args == null || args.isEmpty || args.first is! Map) return;
      final p = Map<String, dynamic>.from(args.first as Map);
      if (p['quizId'] == widget.quiz.id && mounted) {
        setState(
          () => _progress =
              '${p['completed'] ?? p['answered'] ?? 0} of ${p['participants'] ?? 0} participants completed',
        );
      }
    });
    hub.on('MiniQuizEnded', (_) => _ended());
    hub.on('StateRestored', (_) => _startedEvent());
    hub.on('QuizRejoined', (args) {
      if (args == null || args.isEmpty || args.first is! Map) return;
      final p = Map<String, dynamic>.from(args.first as Map);
      if (p['quizId'] != widget.quiz.id) return;
      final state = p['state'];
      if (state is! Map) return;
      final status = state['status'].toString().toLowerCase();
      if (status == 'live') _startedEvent();
      if (status == 'ended') _ended();
    });

    try {
      if (!widget.staff) {
        await ref
            .read(quizControllerProvider)
            .join(widget.classroomId, widget.quiz.id, mini: widget.quiz.isMini);
      }
      await hub.join(widget.quiz.id);
      if (mounted) {
        setState(
          () => _state = 'You’re in the lobby. The quiz will begin when the host starts it.',
        );
      }
    } catch (e) {
      if (mounted) {
        final message = e is ApiException ? e.userMessage : e.toString();
        AppNotification.show(
          context,
          message: message,
          type: AppNotificationType.error,
        );
        context.pop();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startedEvent() {
    if (!mounted || _started) return;
    setState(() => _started = true);
    if (!widget.staff) {
      _transitioning = true;
      unawaited(
        ref.read(activeQuizStoreProvider).save(widget.classroomId, widget.quiz),
      );
      context.go(
        '/classrooms/${widget.classroomId}/quizzes/${widget.quiz.id}/play',
        extra: {'quiz': widget.quiz},
      );
    }
  }

  void _ended() {
    if (!mounted) return;
    if (widget.staff && !widget.quiz.isMini) {
      context.go(
        '/classrooms/${widget.classroomId}/quizzes/${widget.quiz.id}/integrity',
        extra: {'quiz': widget.quiz},
      );
      return;
    }
    context.go(
      '/classrooms/${widget.classroomId}/quizzes/${widget.quiz.id}/results',
      extra: {
        'quiz': widget.quiz,
        'staff': widget.staff,
        'allResults': widget.staff || widget.quiz.isMini,
      },
    );
  }

  Future<void> _startQuiz() async {
    setState(() => _starting = true);
    try {
      await ref
          .read(quizControllerProvider)
          .start(widget.classroomId, widget.quiz.id, mini: widget.quiz.isMini);
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: e is ApiException ? e.userMessage : e.toString(),
          type: AppNotificationType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _endQuiz() async {
    final accepted = await AppDialog.show<bool>(
      context: context,
      title: 'End quiz?',
      content: const Text('Participants will no longer be able to answer.'),
      confirmText: 'End quiz',
      onConfirm: () async => true,
    );
    if (accepted != true || !mounted) return;
    try {
      await ref
          .read(quizControllerProvider)
          .cancel(
            classroomId: widget.classroomId,
            quizId: widget.quiz.id,
            mini: widget.quiz.isMini,
          );
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: e is ApiException ? e.userMessage : e.toString(),
          type: AppNotificationType.error,
        );
      }
    }
  }

  @override
  void dispose() {
    // Never use ref here — the widget is being torn down.
    final hub = _hub;
    if (hub != null && !_transitioning) {
      unawaited(hub.leave());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lobbyView = _LobbyView(
      busy: _busy,
      started: _started,
      state: _state,
      progress: _progress,
      quiz: widget.quiz,
      staff: widget.staff,
      starting: _starting,
      onStart: _startQuiz,
      onEnd: _endQuiz,
      onLeave: () => context.pop(),
    );

    return Scaffold(
      backgroundColor: AppColor.background(context),
      appBar: AppBar(
        backgroundColor: AppColor.background(context),
        title: const Text('Quiz lobby'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: widget.staff && !widget.quiz.isMini
          ? DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TabBar(
                    labelColor: AppColor.primary(context),
                    unselectedLabelColor: AppColor.textSecondary(context),
                    indicatorColor: AppColor.primary(context),
                    tabs: const [
                      Tab(text: 'Lobby'),
                      Tab(text: 'Questions'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        lobbyView,
                        _StaffQuestionsTab(
                          classroomId: widget.classroomId,
                          quiz: widget.quiz,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : lobbyView,
    );
  }
}

class _LobbyView extends StatelessWidget {
  const _LobbyView({
    required this.busy,
    required this.started,
    required this.state,
    required this.progress,
    required this.quiz,
    required this.staff,
    required this.starting,
    required this.onStart,
    required this.onEnd,
    required this.onLeave,
  });
  final bool busy, started, staff, starting;
  final String state;
  final String? progress;
  final QuizModel quiz;
  final VoidCallback onStart, onEnd, onLeave;

  static const double _padding = 24;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final rawMinHeight = constraints.maxHeight.isFinite
          ? constraints.maxHeight - (_padding * 2)
          : 0.0;
      final minHeight = rawMinHeight < 0 ? 0.0 : rawMinHeight;

      return SingleChildScrollView(
        padding: const EdgeInsets.all(_padding),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppColor.primaryLight(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    started ? Icons.play_arrow_rounded : Icons.groups_rounded,
                    size: 38,
                    color: AppColor.primary(context),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  quiz.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: AppColor.foreground(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${quiz.isMini ? 'Mini' : 'Standard'} quiz · ${quiz.questionCount} questions',
                  style: TextStyle(color: AppColor.textSecondary(context)),
                ),
                const SizedBox(height: 22),
                if (busy) const CircularProgressIndicator(),
                if (!busy)
                  Text(
                    started ? 'The quiz is starting.' : state,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColor.textSecondary(context),
                    ),
                  ),
                if (!busy && staff && !started) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: starting ? null : onStart,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(starting ? 'Starting…' : 'Start quiz'),
                  ),
                ],
                if (!busy && staff && started && progress != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    progress!,
                    style: TextStyle(color: AppColor.textSecondary(context)),
                  ),
                ],
                if (!busy && staff && started)
                  OutlinedButton(
                    onPressed: onEnd,
                    child: const Text('End quiz'),
                  ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: onLeave,
                  icon: const Icon(Icons.close),
                  label: const Text('Leave lobby'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _StaffQuestionsTab extends ConsumerWidget {
  const _StaffQuestionsTab({required this.classroomId, required this.quiz});
  final String classroomId;
  final QuizModel quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_quizDetailProvider((classroomId, quiz)));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            e is ApiException ? e.userMessage : e.toString(),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColor.textSecondary(context)),
          ),
        ),
      ),
      data: (detail) {
        if (detail.questions.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                'No questions attached to this quiz yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColor.textSecondary(context)),
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: detail.questions.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final q = detail.questions[index];
            return Container(
              decoration: BoxDecoration(
                color: AppColor.cardBackground(context),
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppElevation.soft(context),
              ),
              child: QuizzieBg(
                padding: const EdgeInsets.all(14),
                variation: QuizzieBgVariation.subtle,
                borderRadius: BorderRadius.circular(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppColor.primaryLight(context),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${q.orderIndex + 1}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColor.primary(context),
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      q.text,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                        color: AppColor.foreground(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...q.options.asMap().entries.map((entry) {
                      final isCorrect = entry.key == q.correctIndex;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(
                              isCorrect
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              size: 14,
                              color: isCorrect
                                  ? Colors.green
                                  : AppColor.textSecondary(context),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${String.fromCharCode(65 + entry.key)}. ${entry.value}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isCorrect
                                      ? Colors.green.shade800
                                      : AppColor.foreground(context),
                                  fontWeight: isCorrect
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
