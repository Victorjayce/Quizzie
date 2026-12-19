import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_colors.dart';
import '../../app/app_elevation.dart';
import '../../app/providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_notification.dart';
import '../../data/models/quiz.dart';
import '../../features/auth/auth_notifier.dart';

final classroomQuizzesProvider = FutureProvider.family<List<QuizModel>, String>(
  (ref, id) => ref.watch(quizControllerProvider).list(id),
);

class QuizListTab extends ConsumerStatefulWidget {
  const QuizListTab({super.key, required this.classroomId, required this.role});
  final String classroomId, role;
  @override
  ConsumerState<QuizListTab> createState() => _QuizListTabState();
}

class _QuizListTabState extends ConsumerState<QuizListTab> {
  @override
  void initState() {
    super.initState();

    final hub = ref.read(classroomHubClientProvider);
    for (final event in const [
      'QuizScheduled',
      'QuizOpened',
      'QuizOngoing',
      'QuizCancelled',
      'QuizEnded',
      'QuizResultsPublished',
    ]) {
      hub.on(event, (args) {
        if (args == null || args.isEmpty || args.first is! Map) return;
        final p = Map<String, dynamic>.from(args.first as Map);
        if (p['classroomId'] != widget.classroomId) return;
        ref.invalidate(classroomQuizzesProvider(widget.classroomId));
      });
    }
  }

  bool get _isStaff => const {
    'owner',
    'assistanttutor',
    'tutor',
  }.contains(widget.role.trim().toLowerCase());

  bool get _isMonitor => widget.role.trim().toLowerCase() == 'monitor';

  bool get _canCreate => _isStaff || _isMonitor;

  Future<void> _cancelQuiz(QuizModel quiz) async {
    final accepted = await AppDialog.show<bool>(
      context: context,
      title: 'Cancel quiz',
      content: Text(
        'Cancel “${quiz.title}”? This cannot be undone — the quiz will no '
        'longer appear in the lobby or be startable.',
        style: TextStyle(
          fontSize: 15,
          color: AppColor.textSecondary(context),
          height: 1.5,
        ),
      ),
      confirmText: 'Cancel quiz',
      onConfirm: () async {
        try {
          await ref
              .read(quizControllerProvider)
              .cancel(
                classroomId: widget.classroomId,
                quizId: quiz.id,
                mini: quiz.isMini,
              );
          return true;
        } catch (e) {
          if (mounted) {
            AppNotification.show(
              context,
              message: e is ApiException ? e.userMessage : e.toString(),
              type: AppNotificationType.error,
            );
          }
          throw Exception('Failed');
        }
      },
    );
    if (accepted == true && mounted) {
      ref.invalidate(classroomQuizzesProvider(widget.classroomId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final classroomId = widget.classroomId;
    final quizzes = ref.watch(classroomQuizzesProvider(classroomId));
    return quizzes.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _message(
        context,
        'Could not load quizzes',
        Icons.cloud_off_outlined,
        action: TextButton.icon(
          onPressed: () =>
              ref.invalidate(classroomQuizzesProvider(classroomId)),
          icon: const Icon(Icons.refresh),
          label: const Text('Try again'),
        ),
      ),
      data: (items) {
        final grouped = <String, List<QuizModel>>{
          'In lobby': [],
          'Ongoing': [],
          'Scheduled': [],
          'Ended': [],
          'Cancelled': [],
        };
        for (final q in items) {
          final s = q.status.toLowerCase();
          final key = s == 'lobby'
              ? 'In lobby'
              : s == 'live'
              ? 'Ongoing'
              : s == 'ended'
              ? 'Ended'
              : s == 'cancelled'
              ? 'Cancelled'
              : 'Scheduled';
          grouped[key]!.add(q);
        }
        final currentUserId = ref.watch(authProvider).value?.id;
        return RefreshIndicator(
          onRefresh: () =>
              ref.refresh(classroomQuizzesProvider(classroomId).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
            children: [
              if (_canCreate)
                _CreateQuizButton(
                  onTap: () => context.push(
                    '/classrooms/$classroomId/quizzes/new',
                    extra: {'role': widget.role},
                  ),
                ),
              if (items.isEmpty) ...[
                const SizedBox(height: 40),
                _emptyState(context),
                const SizedBox(height: 40),
              ] else
                for (final entry in grouped.entries)
                  if (entry.value.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
                      child: Row(
                        children: [
                          Text(
                            entry.key,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColor.foreground(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _count(context, entry.value.length),
                        ],
                      ),
                    ),
                    for (final q in entry.value)
                      _QuizCard(
                        quiz: q,
                        classroomId: classroomId,
                        staff: _isStaff || (_isMonitor && q.isMini),
                        canManage: _isStaff || (_isMonitor && q.isMini),
                        currentUserId: currentUserId,
                        onCancel: () => _cancelQuiz(q),
                      ),
                  ],
            ],
          ),
        );
      },
    );
  }

  Widget _emptyState(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Column(
      children: [
        Icon(Icons.quiz_outlined, size: 48, color: AppColor.primary(context)),
        const SizedBox(height: 14),
        Text(
          'No quizzes yet',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColor.foreground(context),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Scheduled quizzes and live lobbies will show up here.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColor.textSecondary(context)),
        ),
      ],
    ),
  );

  Widget _count(BuildContext c, int n) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: AppColor.primaryLight(c),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      '$n',
      style: TextStyle(
        fontSize: 12,
        color: AppColor.textSecondary(c),
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _CreateQuizButton extends StatelessWidget {
  const _CreateQuizButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: AppColor.background(context),
            borderRadius: BorderRadius.circular(30),
            boxShadow: AppElevation.soft(context),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Create quiz',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColor.primary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _message(
  BuildContext context,
  String title,
  IconData icon, {
  String? subtitle,
  Widget? action,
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
        ?action,
      ],
    ),
  ),
);

class _QuizCard extends ConsumerWidget {
  const _QuizCard({
    required this.quiz,
    required this.classroomId,
    required this.staff,
    required this.canManage,
    required this.currentUserId,
    required this.onCancel,
  });
  final QuizModel quiz;
  final String classroomId;
  final bool staff;
  final bool canManage;
  final String? currentUserId;
  final VoidCallback onCancel;

  Future<void> _confirmJoin(BuildContext context) async {
    final inLobby = quiz.status.toLowerCase() == 'lobby';
    if (inLobby) {
      context.push(
        '/classrooms/$classroomId/quizzes/${quiz.id}/lobby',
        extra: {'quiz': quiz, 'staff': staff},
      );
      return;
    }
    final accepted = await AppDialog.show<bool>(
      context: context,
      title: 'Rejoin quiz?',
      content: Text(
        'Would you like to rejoin ${quiz.title}? You can rejoin only if you '
        'joined while it was in the lobby.',
      ),
      confirmText: 'Rejoin quiz',
      onConfirm: () async => true,
    );
    if (accepted != true || !context.mounted) return;
    context.push(
      '/classrooms/$classroomId/quizzes/${quiz.id}/lobby',
      extra: {'quiz': quiz, 'staff': staff},
    );
  }

  void _openResults(BuildContext context, {bool allResults = false}) {
    context.push(
      '/classrooms/$classroomId/quizzes/${quiz.id}/results',
      extra: {
        'quiz': quiz,
        'staff': staff,
        'allResults': allResults,
        'currentUserId': currentUserId,
      },
    );
  }

  void _openIntegrity(BuildContext context) {
    context.push(
      '/classrooms/$classroomId/quizzes/${quiz.id}/integrity',
      extra: {'quiz': quiz},
    );
  }

  void _openEditor(BuildContext context) {
    context.push(
      '/classrooms/$classroomId/quizzes/${quiz.id}/edit',
      extra: {'quiz': quiz},
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = quiz.status.toLowerCase();
    final isDraftOrLobby = status == 'draft' || status == 'lobby';
    final showMenu = canManage && isDraftOrLobby;

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColor.background(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppElevation.soft(context),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColor.primaryLight(context),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    quiz.isMini ? Icons.bolt_rounded : Icons.quiz_outlined,
                    color: AppColor.primary(context),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quiz.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColor.foreground(context),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        children: [
                          _chip(
                            context,
                            quiz.isMini ? 'Mini' : 'Standard',
                            AppColor.primary(context),
                          ),
                          _chip(
                            context,
                            _statusLabel(quiz.status),
                            _statusColor(status),
                          ),
                          Text(
                            '${quiz.questionCount} questions · ${_date(quiz.scheduledAt)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColor.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (showMenu)
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert,
                      color: AppColor.textSecondary(context),
                    ),
                    onSelected: (action) {
                      if (action == 'edit') _openEditor(context);
                      if (action == 'cancel') onCancel();
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColor.primary(context),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Edit',
                              style: TextStyle(
                                color: AppColor.primary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'cancel',
                        child: Row(
                          children: [
                            Icon(
                              Icons.cancel_outlined,
                              size: 18,
                              color: Colors.red,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Cancel quiz',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (status == 'lobby')
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _confirmJoin(context),
                  icon: const Icon(Icons.meeting_room_outlined),
                  label: const Text('Join lobby'),
                ),
              )
            else if (status == 'live')
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _confirmJoin(context),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Rejoin quiz'),
                ),
              )
            // Staff on ended standard → integrity review first.
            else if (status == 'ended' && staff && !quiz.isMini)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openIntegrity(context),
                  icon: const Icon(Icons.shield_outlined),
                  label: const Text('Review & results'),
                ),
              )
            // Staff on ended mini → results (auto-published).
            else if (status == 'ended' && staff && quiz.isMini)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openResults(context, allResults: true),
                  icon: const Icon(Icons.analytics_outlined),
                  label: const Text('View results'),
                ),
              )
            // Student on ended mini → both buttons.
            else if (status == 'ended' && quiz.isMini)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openResults(context),
                    icon: const Icon(Icons.person_outline_rounded),
                    label: const Text('View your result'),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openResults(context, allResults: true),
                    icon: const Icon(Icons.groups_outlined),
                    label: const Text('View all results'),
                  ),
                ],
              )
            // Student on ended standard → own result only.
            else if (status == 'ended')
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openResults(context),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: const Text('View result'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _date(DateTime d) =>
      '${d.day}/${d.month} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  String _statusLabel(String s) {
    switch (s.toLowerCase()) {
      case 'lobby':
        return 'In lobby';
      case 'live':
        return 'Ongoing';
      case 'ended':
        return 'Ended';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Scheduled';
    }
  }

  Color _statusColor(String s) => s == 'lobby'
      ? Colors.orange
      : s == 'live'
      ? Colors.green
      : s == 'ended'
      ? Colors.blueGrey
      : s == 'cancelled'
      ? Colors.red.shade400
      : Colors.blue;

  Widget _chip(BuildContext c, String t, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      t,
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
    ),
  );
}
