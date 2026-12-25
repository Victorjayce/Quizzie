import 'package:quizzie/core/widgets/app_button.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../app/providers.dart';
import '../core/network/api_exception.dart';
import '../core/widgets/app_notification.dart';
import '../core/widgets/app_dialog.dart';
import '../core/realtime/quiz_hub_client.dart';
import '../data/models/quiz.dart';

class QuizPlayerScreen extends ConsumerStatefulWidget {
  const QuizPlayerScreen({
    super.key,
    required this.classroomId,
    required this.quiz,
  });
  final String classroomId;
  final QuizModel quiz;
  @override
  ConsumerState<QuizPlayerScreen> createState() => _QuizPlayerScreenState();
}

class _QuizPlayerScreenState extends ConsumerState<QuizPlayerScreen> {
  QuizSessionState? _state;
  int? _selected;
  bool _busy = true, _loading = false, _expired = false;
  Timer? _ticker;
  QuizHubClient? _hub;
  bool _fetching = false;
  int _seconds = 0;
  @override
  void initState() {
    super.initState();
    final hub = ref.read(quizHubClientProvider);
    _hub = hub;
    hub.on('QuizEnded', (_) => _ended());
    hub.on('MiniQuizEnded', (_) => _ended());
    hub.on('QuizRejoined', _rejoined);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await hub.join(widget.quiz.id);
      } catch (_) {}
      if (mounted) await _load();
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final q = _state?.question;
      if (q == null || !mounted) return;
      final left = (q.endsAt.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil();
      if (left != _seconds) {
        setState(() => _seconds = left.clamp(0, 999999).toInt());
      }
      if (left <= 0 && !_expired) {
        _expired = true;
        unawaited(_load());
      }
    });
  }

  Future<void> _load() async {
    if (_fetching) return;
    _fetching = true;
    try {
      final s = await ref
          .read(quizControllerProvider)
          .state(widget.classroomId, widget.quiz.id, mini: widget.quiz.isMini);
      if (!mounted) return;
      setState(() {
        _state = s;
        _selected = s.selectedIndex;
        _busy = false;
        _expired = false;
        _seconds =
            s.question?.endsAt
                .difference(DateTime.now())
                .inSeconds
                .clamp(0, 999999)
                .toInt() ??
            0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppNotification.show(
        context,
        message: e is ApiException ? e.userMessage : e.toString(),
        type: AppNotificationType.error,
      );
    } finally {
      _fetching = false;
      if (mounted) _expired = false;
    }
  }

  Future<void> _submit() async {
    final s = _state, q = s?.question;
    if (q == null || _selected == null || _loading) return;
    setState(() => _loading = true);
    try {
      final next = await ref
          .read(quizControllerProvider)
          .answer(
            widget.classroomId,
            widget.quiz.id,
            mini: widget.quiz.isMini,
            questionId: q.id,
            selectedIndex: _selected!,
          );
      if (mounted) {
        setState(() {
          _state = next;
          _selected = next.selectedIndex;
          _seconds =
              ((next.question?.endsAt
                              .difference(DateTime.now())
                              .inMilliseconds ??
                          0) /
                      1000)
                  .ceil()
                  .clamp(0, 999999)
                  .toInt();
          _expired = false;
        });
      }
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: e is ApiException ? e.userMessage : e.toString(),
          type: AppNotificationType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _ended() {
    if (!mounted) return;
    ref.read(activeQuizStoreProvider).clear();
    context.go(
      '/classrooms/${widget.classroomId}/quizzes/${widget.quiz.id}/results',
      extra: {'quiz': widget.quiz, 'staff': false, 'allResults': false},
    );
  }

  void _rejoined(List<Object?>? args) async {
    if (!mounted || args == null || args.isEmpty || args.first is! Map) return;
    final p = Map<String, dynamic>.from(args.first as Map);
    if (p['quizId'] != widget.quiz.id || p['isRejoin'] != true) return;
    final ok = await AppDialog.show<bool>(
      context: context,
      title: 'Rejoin quiz?',
      content: const Text(
        'You’re currently in an ongoing quiz session. Would you like to rejoin?',
      ),
      confirmText: 'Rejoin quiz',
      onConfirm: () async => true,
    );
    if (ok == true && mounted) await _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    final hub = _hub;
    if (hub != null) unawaited(hub.leave());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _state, q = s?.question;
    return Scaffold(
      backgroundColor: AppColor.background(context),
      appBar: AppBar(
        title: Text(widget.quiz.title),
        backgroundColor: AppColor.background(context),
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : s?.isCompleted == true
          ? const Center(
              child: Text(
                'Your answers are saved. Waiting for the quiz to end…',
              ),
            )
          : q == null
          ? const Center(child: Text('Waiting for the quiz to start…'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Question ${q.index + 1} of ${q.total}',
                  style: TextStyle(color: AppColor.textSecondary(context)),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: q.total == 0 ? 0 : (q.index + 1) / q.total,
                ),
                const SizedBox(height: 14),
                Text(
                  '$_seconds seconds',
                  style: TextStyle(
                    color: AppColor.primary(context),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  q.text,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppColor.foreground(context),
                  ),
                ),
                const SizedBox(height: 18),
                RadioGroup<int>(
                  groupValue: _selected,
                  onChanged: (v) {
                    if (!_loading) setState(() => _selected = v);
                  },
                  child: Column(
                    children: List.generate(
                      q.options.length,
                      (i) => Card(
                        color: AppColor.cardBackground(context),
                        child: RadioListTile<int>(
                          value: i,
                          enabled: !_loading,
                          title: Text(q.options[i]),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AppButton.filled(
                  onPressed: _loading || _selected == null ? null : _submit,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : const Text('Submit answer'),
                ),
              ],
            ),
    );
  }
}
