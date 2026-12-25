import 'package:quizzie/core/widgets/app_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../app/providers.dart';
import '../core/network/api_exception.dart';
import '../core/widgets/app_notification.dart';
import '../data/models/quiz.dart';

class QuizIntegrityScreen extends ConsumerStatefulWidget {
  const QuizIntegrityScreen({
    super.key,
    required this.classroomId,
    required this.quiz,
  });
  final String classroomId;
  final QuizModel quiz;
  @override
  ConsumerState<QuizIntegrityScreen> createState() =>
      _QuizIntegrityScreenState();
}

class _QuizIntegrityScreenState extends ConsumerState<QuizIntegrityScreen> {
  Map<String, dynamic>? _report;
  bool _busy = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ref
          .read(quizControllerProvider)
          .flags(widget.classroomId, widget.quiz.id);
      if (mounted) setState(() => _report = r);
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: e is ApiException ? e.userMessage : e.toString(),
          type: AppNotificationType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resolve(String id, bool accept) async {
    try {
      await ref
          .read(quizControllerProvider)
          .resolveFlag(widget.classroomId, widget.quiz.id, id, accept: accept);
      await _load();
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

  Future<void> _publish() async {
    try {
      await ref
          .read(quizControllerProvider)
          .publish(widget.classroomId, widget.quiz.id);
      if (mounted) {
        context.go(
          '/classrooms/${widget.classroomId}/quizzes/${widget.quiz.id}/results',
          extra: {'quiz': widget.quiz, 'staff': true, 'allResults': true},
        );
      }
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
  Widget build(BuildContext context) {
    final flags = (_report?['flags'] as List?) ?? const [];
    final pending = (_report?['totalPending'] as num?)?.toInt() ?? 0;
    return Scaffold(
      backgroundColor: AppColor.background(context),
      appBar: AppBar(
        title: const Text('Integrity review'),
        backgroundColor: AppColor.background(context),
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '$pending flagged answers need review',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColor.foreground(context),
                  ),
                ),
                const SizedBox(height: 12),
                for (final raw in flags.whereType<Map>())
                  ..._flagCards(Map<String, dynamic>.from(raw)),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppButton.outlined(
                          onPressed: () => context.pushReplacement(
                            '/classrooms/${widget.classroomId}/quizzes/${widget.quiz.id}/results',
                            extra: {
                              'quiz': widget.quiz,
                              'staff': true,
                              'allResults': true,
                            },
                          ),
                          icon: const Icon(Icons.analytics_outlined, size: 18),
                          label: const Text('View results'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColor.primary(context),
                            side: BorderSide(
                              color: AppColor.primary(context)
                                  .withValues(alpha: 0.3),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton.filled(
                          onPressed: pending == 0 ? _publish : null,
                          icon: const Icon(Icons.publish_outlined, size: 18),
                          label: const Text('Publish'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  List<Widget> _flagCards(Map<String, dynamic> flag) {
    final out = <Widget>[
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          (flag['flag'] ?? 'Integrity flag').toString(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    ];
    for (final qr
        in (flag['questions'] as List? ?? const []).whereType<Map>()) {
      final q = Map<String, dynamic>.from(qr);
      out.add(
        Card(
          color: AppColor.cardBackground(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${((q['questionIndex'] as num?)?.toInt() ?? 0) + 1}. ${q['questionText'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                for (final sr
                    in (q['students'] as List? ?? const []).whereType<Map>())
                  ..._studentCard(Map<String, dynamic>.from(sr)),
              ],
            ),
          ),
        ),
      );
    }
    return out;
  }

  List<Widget> _studentCard(Map<String, dynamic> s) {
    final id = (s['answerId'] ?? '').toString();
    return [
      ListTile(
        title: Text((s['userName'] ?? 'Student').toString()),
        subtitle: Text('Selected ${s['selectedIndex']} · ${s['reviewState']}'),
        trailing: Wrap(
          children: [
            IconButton(
              onPressed: () => _resolve(id, true),
              icon: const Icon(Icons.check, color: Colors.green),
            ),
            IconButton(
              onPressed: () => _resolve(id, false),
              icon: const Icon(Icons.close, color: Colors.red),
            ),
          ],
        ),
      ),
    ];
  }
}
