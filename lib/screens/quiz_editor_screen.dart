import 'package:quizzie/core/widgets/app_button.dart';

import '../core/widgets/quizzie_bg.dart';
import '../core/widgets/glass_dropdown.dart';
import '../core/widgets/glass_border.dart';
import '../core/widgets/floating_icon_button.dart';
import '../core/widgets/app_field.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../app/providers.dart';
import '../core/network/api_exception.dart';
import '../core/widgets/app_notification.dart';
import '../data/models/quiz.dart';
import '../data/models/topic.dart';
import '../features/classrooms/question_bank_notifier.dart';

class QuizEditorScreen extends ConsumerStatefulWidget {
  const QuizEditorScreen({
    super.key,
    required this.classroomId,
    required this.role,
    this.existing,
    this.startNow = false,
  });
  final String classroomId;
  final String role;
  final QuizModel? existing;
  final bool startNow;

  @override
  ConsumerState<QuizEditorScreen> createState() => _QuizEditorScreenState();
}

class _QuizEditorScreenState extends ConsumerState<QuizEditorScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  bool get _isStaff => const {
    'owner',
    'assistanttutor',
    'tutor',
  }.contains(widget.role.trim().toLowerCase());

  bool get _isMonitor => widget.role.trim().toLowerCase() == 'monitor';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 64),
              child: _isEdit ? _buildEditBody() : _buildCreateBody(),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: FloatingIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: () => context.pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateBody() {
    return _CreatePhase(
      classroomId: widget.classroomId,
      isMonitorOnly: _isMonitor && !_isStaff,
      onCreated: (quiz, startNow) {
        if (quiz.isMini) {
          if (startNow) {
            context.pushReplacement(
              '/classrooms/${widget.classroomId}/quizzes/${quiz.id}/lobby',
              extra: {'quiz': quiz, 'staff': true},
            );
          } else {
            context.pop();
          }
          return;
        }
        context.pushReplacement(
          '/classrooms/${widget.classroomId}/quizzes/${quiz.id}/edit',
          extra: {'quiz': quiz, 'role': widget.role, 'startNow': startNow},
        );
      },
    );
  }

  Widget _buildEditBody() {
    final quiz = widget.existing!;
    final status = quiz.status.toLowerCase();
    if (quiz.isMini) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              quiz.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text('${quiz.questionCount} questions selected automatically'),
            if (status == 'draft')
              Expanded(
                child: _UpdateDetailsPhase(
                  classroomId: widget.classroomId,
                  quiz: quiz,
                  onSaved: () => setState(() {}),
                ),
              ),
          ],
        ),
      );
    }
    final canEditMeta = status == 'draft';
    final canEditQuestions = status == 'draft' || status == 'lobby';

    if (!canEditQuestions) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            'This quiz can no longer be edited — it has already '
            '${status == 'live' ? 'started' : status}.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColor.textSecondary(context)),
          ),
        ),
      );
    }

    return Column(
      children: [
        // If metadata can't be edited, hide the Details tab and show only Questions.
        if (!canEditMeta)
          Expanded(
            child: _QuestionsPhase(
              classroomId: widget.classroomId,
              quiz: quiz,
              onSaved: _afterQuestionsSaved,
            ),
          )
        else ...[
          TabBar(
            controller: _tabs,
            labelColor: AppColor.primary(context),
            unselectedLabelColor: AppColor.textSecondary(context),
            indicatorColor: AppColor.primary(context),
            tabs: const [
              Tab(text: 'Details'),
              Tab(text: 'Questions'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _UpdateDetailsPhase(
                  classroomId: widget.classroomId,
                  quiz: quiz,
                  onSaved: () => setState(() {}),
                ),
                _QuestionsPhase(
                  classroomId: widget.classroomId,
                  quiz: quiz,
                  onSaved: _afterQuestionsSaved,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _afterQuestionsSaved() {
    if (!widget.startNow) return;
    context.pushReplacement(
      '/classrooms/${widget.classroomId}/quizzes/${widget.existing!.id}/lobby',
      extra: {'quiz': widget.existing, 'staff': true},
    );
  }
}

// ---------------------------------------------------------------------------
// Create phase
// ---------------------------------------------------------------------------

class _CreatePhase extends ConsumerStatefulWidget {
  const _CreatePhase({
    required this.classroomId,
    required this.isMonitorOnly,
    required this.onCreated,
  });
  final String classroomId;
  final bool isMonitorOnly;
  final void Function(QuizModel, bool) onCreated;

  @override
  ConsumerState<_CreatePhase> createState() => _CreatePhaseState();
}

class _CreatePhaseState extends ConsumerState<_CreatePhase> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  bool _isMini = false;
  int _seconds = 30;
  bool _immediate = true;
  DateTime? _scheduledDate;
  bool _saving = false;
  final Set<String> _topicIds = {};
  final _amount = TextEditingController(text: '5');
  Future<List<TopicModel>>? _topics;
  QuizModel? _created;

  static const _presets = [15, 30, 45, 60, 90, 120, 180];

  @override
  void initState() {
    super.initState();
    if (widget.isMonitorOnly) _isMini = true;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null) return;
    setState(() {
      _scheduledDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = int.tryParse(_amount.text.trim());
    if (_isMini &&
        (_topicIds.isEmpty || amount == null || amount < 1 || amount > 100)) {
      AppNotification.show(
        context,
        message: 'Choose topics and enter 1–100 questions.',
        type: AppNotificationType.error,
      );
      return;
    }
    if (!_immediate && _scheduledDate == null) {
      AppNotification.show(
        context,
        message: 'Pick a schedule date or switch to start now.',
        type: AppNotificationType.error,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final quiz =
          _created ??
          await ref
              .read(quizControllerProvider)
              .create(
                classroomId: widget.classroomId,
                title: _title.text.trim(),
                timeLimitSeconds: _seconds,
                scheduledAt: _immediate ? null : _scheduledDate,
                mini: _isMini,
              );
      _created = quiz;
      if (_isMini) {
        final count = await ref
            .read(quizControllerProvider)
            .drawMini(widget.classroomId, quiz.id, _topicIds.toList(), amount!);
        if (!mounted) return;
        widget.onCreated(
          QuizModel(
            id: quiz.id,
            title: quiz.title,
            status: quiz.status,
            type: quiz.type,
            timeLimitSeconds: quiz.timeLimitSeconds,
            scheduledAt: quiz.scheduledAt,
            questionCount: count,
          ),
          _immediate,
        );
        return;
      }
      if (!mounted) return;
      AppNotification.show(
        context,
        message: 'Quiz created. Add questions next.',
        type: AppNotificationType.success,
      );
      widget.onCreated(quiz, _immediate);
    } catch (e) {
      if (!mounted) return;
      AppNotification.show(
        context,
        message: e is ApiException ? e.userMessage : e.toString(),
        type: AppNotificationType.error,
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Quiz type',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColor.foreground(context),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TypeTile(
                  label: 'Standard',
                  subtitle: 'Staff reviewed',
                  icon: Icons.quiz_outlined,
                  selected: !_isMini,
                  enabled: !widget.isMonitorOnly,
                  onTap: () => setState(() => _isMini = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TypeTile(
                  label: 'Mini',
                  subtitle: 'Auto-published',
                  icon: Icons.bolt_rounded,
                  selected: _isMini,
                  enabled: true,
                  onTap: () => setState(() => _isMini = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AppField(
            child: TextFormField(
              controller: _title,
              maxLength: 120,
              decoration: AppField.decoration(context, labelText: "Title"),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Title is required' : null,
            ),
          ),
          const SizedBox(height: 16),
          AppField(
            child: GlassDropdown<int>(
              value: _seconds,
              decoration: AppField.decoration(
                context,
                labelText: "Time per question",
              ),
              items: _presets
                  .map(
                    (s) =>
                        DropdownMenuItem(value: s, child: Text('$s seconds')),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _seconds = v ?? 30),
            ),
          ),
          const SizedBox(height: 24),
          if (_isMini) ...[
            FutureBuilder<List<TopicModel>>(
              future: _topics ??= ref
                  .read(questionControllerProvider)
                  .listTopics(widget.classroomId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Could not load topics: ${snapshot.error}');
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                return Wrap(
                  spacing: 8,
                  children: snapshot.data!
                      .map(
                        (topic) => GlassBorder(
                          borderRadius: BorderRadius.circular(20),
                          color: _topicIds.contains(topic.id)
                              ? AppColor.primary(context)
                              : AppColor.glassSurface(context),
                          child: FilterChip(
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            label: Text(topic.name),
                            selected: _topicIds.contains(topic.id),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _topicIds.add(topic.id);
                              } else {
                                _topicIds.remove(topic.id);
                              }
                            }),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 12),
            AppField(
              child: TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                decoration: AppField.decoration(
                  context,
                  labelText: "Number of questions",
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
          Text(
            'Schedule',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColor.foreground(context),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start now (opens lobby)',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColor.foreground(context),
                      ),
                    ),
                    Text(
                      _immediate
                          ? 'Quiz will be in the lobby immediately — students can join.'
                          : _scheduledDate == null
                          ? 'Pick a date and time.'
                          : _formatDate(_scheduledDate!),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColor.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              GlassBorder(
                borderRadius: BorderRadius.circular(24),
                child: Switch(
                  value: _immediate,
                  activeThumbColor: Colors.green,
                  inactiveThumbColor: Colors.grey,
                  inactiveTrackColor: Colors.grey.withValues(alpha: 0.35),
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  onChanged: (v) => setState(() => _immediate = v),
                ),
              ),
            ],
          ),
          if (!_immediate) ...[
            const SizedBox(height: 8),
            AppButton.outlined(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(
                _scheduledDate == null
                    ? 'Pick date & time'
                    : _formatDate(_scheduledDate!),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColor.primary(context),
                side: BorderSide(
                  color: AppColor.primary(context).withValues(alpha: 0.3),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          AppButton.filled(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Create quiz'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day}/${d.month}/${d.year} at '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });
  final String label, subtitle;
  final IconData icon;
  final bool selected, enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? AppColor.textSecondary(context)
        : selected
        ? AppColor.primary(context)
        : AppColor.textSecondary(context);
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: GlassBorder(
          borderRadius: BorderRadius.circular(14),
          color: selected ? AppColor.primaryLight(context) : AppColor.cardBackground(context),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? AppColor.primaryLight(context)
                  : AppColor.cardBackground(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColor.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Update details phase
// ---------------------------------------------------------------------------

class _UpdateDetailsPhase extends ConsumerStatefulWidget {
  const _UpdateDetailsPhase({
    required this.classroomId,
    required this.quiz,
    required this.onSaved,
  });
  final String classroomId;
  final QuizModel quiz;
  final VoidCallback onSaved;

  @override
  ConsumerState<_UpdateDetailsPhase> createState() =>
      _UpdateDetailsPhaseState();
}

class _UpdateDetailsPhaseState extends ConsumerState<_UpdateDetailsPhase> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late int _seconds;
  late DateTime _scheduled;
  bool _saving = false;

  static const _presets = [15, 30, 45, 60, 90, 120, 180];

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.quiz.title);
    _seconds = widget.quiz.timeLimitSeconds;
    _scheduled = widget.quiz.scheduledAt;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduled.isAfter(now)
          ? _scheduled
          : now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduled),
    );
    if (time == null) return;
    setState(() {
      _scheduled = DateTime(
        picked.year,
        picked.month,
        picked.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(quizControllerProvider)
          .update(
            classroomId: widget.classroomId,
            quizId: widget.quiz.id,
            title: _title.text.trim(),
            timeLimitSeconds: _seconds,
            scheduledAt: _scheduled,
            mini: widget.quiz.isMini,
          );
      if (!mounted) return;
      AppNotification.show(
        context,
        message: 'Quiz details saved.',
        type: AppNotificationType.success,
      );
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      AppNotification.show(
        context,
        message: e is ApiException ? e.userMessage : e.toString(),
        type: AppNotificationType.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          AppField(
            child: TextFormField(
              controller: _title,
              maxLength: 120,
              decoration: AppField.decoration(context, labelText: "Title"),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Title is required' : null,
            ),
          ),
          const SizedBox(height: 16),
          AppField(
            child: GlassDropdown<int>(
              value: _presets.contains(_seconds) ? _seconds : 30,
              decoration: AppField.decoration(
                context,
                labelText: "Time per question",
              ),
              items: _presets
                  .map(
                    (s) =>
                        DropdownMenuItem(value: s, child: Text('$s seconds')),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _seconds = v ?? _seconds),
            ),
          ),
          const SizedBox(height: 16),
          AppButton.outlined(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(
              'Scheduled: ${_scheduled.day}/${_scheduled.month}/${_scheduled.year} '
              '${_scheduled.hour.toString().padLeft(2, '0')}:${_scheduled.minute.toString().padLeft(2, '0')}',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColor.primary(context),
              side: BorderSide(
                color: AppColor.primary(context).withValues(alpha: 0.3),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const SizedBox(height: 28),
          AppButton.filled(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save changes'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Questions phase
// ---------------------------------------------------------------------------

class _QuestionsPhase extends ConsumerStatefulWidget {
  const _QuestionsPhase({
    required this.classroomId,
    required this.quiz,
    this.onSaved,
  });
  final String classroomId;
  final QuizModel quiz;
  final VoidCallback? onSaved;

  @override
  ConsumerState<_QuestionsPhase> createState() => _QuestionsPhaseState();
}

class _QuestionsPhaseState extends ConsumerState<_QuestionsPhase> {
  QuizDetailModel? _detail;
  bool _loading = true;
  String? _error;

  // Draw state
  final Set<String> _selectedTopicIds = {};
  final _countController = TextEditingController();
  bool _drawing = false;
  List<DrawnQuestionModel>? _candidates;
  final Set<String> _selectedQuestionIds = {};
  bool _savingQuestions = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ref
          .read(quizControllerProvider)
          .getDetail(
            classroomId: widget.classroomId,
            quizId: widget.quiz.id,
            mini: widget.quiz.isMini,
          );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.userMessage : e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _draw() async {
    if (_selectedTopicIds.isEmpty) {
      AppNotification.show(
        context,
        message: 'Select at least one topic.',
        type: AppNotificationType.error,
      );
      return;
    }
    setState(() {
      _drawing = true;
      _candidates = null;
      _selectedQuestionIds.clear();
    });
    try {
      final drawn = await ref
          .read(quizControllerProvider)
          .draw(
            classroomId: widget.classroomId,
            quizId: widget.quiz.id,
            topicIds: _selectedTopicIds.toList(),
            count: int.tryParse(_countController.text.trim()),
            mini: widget.quiz.isMini,
          );
      if (!mounted) return;
      setState(() {
        _candidates = drawn;
        _selectedQuestionIds.addAll(drawn.map((q) => q.id));
      });
    } catch (e) {
      if (!mounted) return;
      AppNotification.show(
        context,
        message: e is ApiException ? e.userMessage : e.toString(),
        type: AppNotificationType.error,
      );
    } finally {
      if (mounted) setState(() => _drawing = false);
    }
  }

  Future<void> _saveQuestions() async {
    if (_selectedQuestionIds.isEmpty) {
      AppNotification.show(
        context,
        message: 'Select at least one question.',
        type: AppNotificationType.error,
      );
      return;
    }
    setState(() => _savingQuestions = true);
    try {
      final updated = await ref
          .read(quizControllerProvider)
          .saveQuestions(
            classroomId: widget.classroomId,
            quizId: widget.quiz.id,
            questionIds: _selectedQuestionIds.toList(),
            mini: widget.quiz.isMini,
          );
      if (!mounted) return;
      setState(() {
        _detail = updated;
        _candidates = null;
        _selectedQuestionIds.clear();
        _selectedTopicIds.clear();
        _countController.clear();
      });
      AppNotification.show(
        context,
        message: 'Questions saved.',
        type: AppNotificationType.success,
      );
      widget.onSaved?.call();
    } catch (e) {
      if (!mounted) return;
      AppNotification.show(
        context,
        message: e is ApiException ? e.userMessage : e.toString(),
        type: AppNotificationType.error,
      );
    } finally {
      if (mounted) setState(() => _savingQuestions = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 40,
                color: AppColor.textSecondary(context),
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColor.textSecondary(context)),
              ),
              const SizedBox(height: 12),
              AppButton.text(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final currentQuestions = _detail?.questions ?? const <QuizQuestionModel>[];
    final topics =
        ref.watch(questionBankProvider(widget.classroomId)).value?.topics ??
        const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      children: [
        if (currentQuestions.isNotEmpty && _candidates == null) ...[
          Row(
            children: [
              Text(
                'Current questions',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColor.foreground(context),
                ),
              ),
              const SizedBox(width: 8),
              _Badge(text: '${currentQuestions.length}'),
            ],
          ),
          const SizedBox(height: 10),
          ...currentQuestions.map(
            (q) => _QuestionCard(
              number: q.orderIndex + 1,
              text: q.text,
              options: q.options,
              correctIndex: q.correctIndex,
              selected: false,
              selectable: false,
              onToggle: null,
            ),
          ),
          const SizedBox(height: 12),
          AppButton.outlined(
            onPressed: () => setState(() => _candidates = const []),
            icon: const Icon(Icons.autorenew_rounded, size: 18),
            label: const Text('Change questions'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColor.primary(context),
              side: BorderSide(
                color: AppColor.primary(context).withValues(alpha: 0.3),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ] else ...[
          Text(
            'Draw questions',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColor.foreground(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pick the topics to draw from, optionally cap the amount, then '
            'review and save your selection.',
            style: TextStyle(
              fontSize: 12,
              color: AppColor.textSecondary(context),
            ),
          ),
          const SizedBox(height: 14),
          if (topics.isEmpty)
            Text(
              'No topics yet — create some in the Question Bank first.',
              style: TextStyle(color: AppColor.textSecondary(context)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: topics
                  .map(
                    (t) => GlassBorder(
                      borderRadius: BorderRadius.circular(20),
                      color: _selectedTopicIds.contains(t.id)
                          ? AppColor.primary(context)
                          : AppColor.glassSurface(context),
                      child: FilterChip(
                        label: Text(t.name),
                        selected: _selectedTopicIds.contains(t.id),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _selectedTopicIds.add(t.id);
                          } else {
                            _selectedTopicIds.remove(t.id);
                          }
                        }),
                        selectedColor: AppColor.primary(context),
                        backgroundColor: AppColor.cardBackground(context),
                        labelStyle: TextStyle(
                          color: _selectedTopicIds.contains(t.id)
                              ? Colors.white
                              : AppColor.foreground(context),
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        side: BorderSide.none,
                        showCheckmark: false,
                      ),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 12),
          AppField(
            child: TextField(
              controller: _countController,
              keyboardType: TextInputType.number,
              decoration: AppField.decoration(
                context,
                labelText: "How many questions? (leave blank for all)",
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppButton.filled(
            onPressed: _drawing ? null : _draw,
            icon: _drawing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.shuffle_rounded, size: 18),
            label: Text(_drawing ? 'Drawing…' : 'Draw questions'),
          ),
          if (_candidates != null) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Text(
                  'Candidates',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColor.foreground(context),
                  ),
                ),
                const SizedBox(width: 8),
                _Badge(
                  text: '${_selectedQuestionIds.length}/${_candidates!.length}',
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_candidates!.isEmpty)
              Text(
                'No questions drawn — try different topics.',
                style: TextStyle(color: AppColor.textSecondary(context)),
              )
            else
              ..._candidates!.asMap().entries.map(
                (entry) => _QuestionCard(
                  number: entry.key + 1,
                  text: entry.value.text,
                  options: entry.value.options,
                  correctIndex: entry.value.correctIndex,
                  topicName: entry.value.topicName,
                  selected: _selectedQuestionIds.contains(entry.value.id),
                  selectable: true,
                  onToggle: () => setState(() {
                    if (_selectedQuestionIds.contains(entry.value.id)) {
                      _selectedQuestionIds.remove(entry.value.id);
                    } else {
                      _selectedQuestionIds.add(entry.value.id);
                    }
                  }),
                ),
              ),
            const SizedBox(height: 16),
            AppButton.filled(
              onPressed: _savingQuestions ? null : _saveQuestions,
              icon: _savingQuestions
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined, size: 18),
              label: Text(
                _savingQuestions
                    ? 'Saving…'
                    : 'Update quiz (${_selectedQuestionIds.length})',
              ),
            ),
            const SizedBox(height: 8),
            AppButton.text(
              onPressed: () => setState(() {
                _candidates = null;
                _selectedQuestionIds.clear();
              }),
              child: const Text('Cancel'),
            ),
          ],
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared bits
// ---------------------------------------------------------------------------

class _Badge extends StatelessWidget {
  const _Badge({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColor.primaryLight(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColor.primary(context),
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.topicName,
    this.selected = false,
    required this.selectable,
    this.onToggle,
  });
  final int number;
  final String text;
  final List<String> options;
  final int correctIndex;
  final String? topicName;
  final bool selected;
  final bool selectable;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColor.cardBackground(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: QuizzieBg(
        variant: true,
        padding: const EdgeInsets.all(14),
        variation: selected
            ? QuizzieBgVariation.soft
            : QuizzieBgVariation.subtle,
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
                    '$number',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColor.primary(context),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (topicName != null)
                  Expanded(
                    child: Text(
                      topicName!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColor.textSecondary(context),
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (selectable)
                  Semantics(
                    checked: selected,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onToggle,
                      child: SizedBox.square(
                        dimension: 32,
                        child: QuizzieBg(
                          shape: BoxShape.circle,
                          mode: QuizzieBgMode.nodoodle,
                          color: selected ? Colors.green : Colors.grey,
                          variation: QuizzieBgVariation.soft,
                          child: Icon(
                            selected
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: 17,
                            color: selected
                                ? Colors.green
                                : AppColor.textSecondary(context),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: AppColor.foreground(context),
              ),
            ),
            const SizedBox(height: 10),
            ...options.asMap().entries.map((entry) {
              final isCorrect = entry.key == correctIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: GlassBorder(
                  borderRadius: BorderRadius.circular(8),
                  color: isCorrect
                      ? Colors.green.withValues(alpha: 0.06)
                      : AppColor.background(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isCorrect
                          ? Colors.green.withValues(alpha: 0.06)
                          : AppColor.background(context),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${String.fromCharCode(65 + entry.key)}. ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isCorrect
                                ? Colors.green.shade800
                                : AppColor.textSecondary(context),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontSize: 12,
                              color: isCorrect
                                  ? Colors.green.shade800
                                  : AppColor.foreground(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
