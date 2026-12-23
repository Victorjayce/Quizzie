import '../core/widgets/app_field.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../app/app_elevation.dart';
import '../core/widgets/app_dialog.dart';
import '../core/widgets/app_notification.dart';
import '../data/models/question.dart';
import '../features/classrooms/question_bank_notifier.dart';

/// Pure content widget used by both the inline overlay (QuestionBankScreen)
/// and the standalone route wrapper (QuestionEditorScreen).
class QuestionEditorView extends ConsumerStatefulWidget {
  final String classroomId;
  final QuestionModel? existingQuestion;
  final VoidCallback onClose;
  final VoidCallback onSaveSuccess;

  const QuestionEditorView({
    super.key,
    required this.classroomId,
    this.existingQuestion,
    required this.onClose,
    required this.onSaveSuccess,
  });

  @override
  ConsumerState<QuestionEditorView> createState() => _QuestionEditorViewState();
}

class _QuestionEditorViewState extends ConsumerState<QuestionEditorView> {
  final _formKey = GlobalKey<FormState>();
  final _textController = TextEditingController();
  final List<TextEditingController> _optionControllers = List.generate(
    5,
    (_) => TextEditingController(),
  );
  int _correctIndex = 0;
  String? _selectedTopicId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final q = widget.existingQuestion;
    if (q != null) {
      _textController.text = q.text;
      for (var i = 0; i < q.options.length; i++) {
        if (i < 5) _optionControllers[i].text = q.options[i];
      }
      _correctIndex = q.correctIndex;
      _selectedTopicId = q.topicId;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTopicId == null) {
      AppNotification.show(
        context,
        message: 'Please select a topic.',
        type: AppNotificationType.error,
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref
          .read(questionBankProvider(widget.classroomId).notifier)
          .saveQuestion(
            existing: widget.existingQuestion,
            text: _textController.text.trim(),
            options: _optionControllers.map((c) => c.text.trim()).toList(),
            correctIndex: _correctIndex,
            topicId: _selectedTopicId!,
          );
      if (mounted) {
        AppNotification.show(
          context,
          message: widget.existingQuestion == null
              ? 'Question added.'
              : 'Question updated.',
          type: AppNotificationType.success,
        );
        widget.onSaveSuccess();
      }
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'Failed to save: $e',
          type: AppNotificationType.error,
        );
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _createTopic() async {
    var name = '';
    final formKey = GlobalKey<FormState>();
    final saved = await AppDialog.show<String>(
      context: context,
      title: 'New Topic',
      formKey: formKey,
      content: AppField(
        child: TextFormField(
          autofocus: true,
          decoration: AppField.decoration(context, labelText: "Topic Name"),
          onChanged: (v) => name = v,
          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
        ),
      ),
      confirmText: 'Add',
      onConfirm: () async => name.trim(),
    );

    if (saved != null && mounted) {
      try {
        await ref
            .read(questionBankProvider(widget.classroomId).notifier)
            .addTopic(saved);
        final updatedTopics =
            ref.read(questionBankProvider(widget.classroomId)).value?.topics ??
            [];
        final newTopic = updatedTopics
            .where((t) => t.name == saved)
            .firstOrNull;
        if (newTopic != null) setState(() => _selectedTopicId = newTopic.id);
      } catch (e) {
        if (mounted) {
          AppNotification.show(
            context,
            message: 'Failed to add topic: $e',
            type: AppNotificationType.error,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics =
        ref.watch(questionBankProvider(widget.classroomId)).value?.topics ?? [];

    return Column(
      children: [
        // ---- Custom toolbar (replaces AppBar) ----
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.close, color: AppColor.foreground(context)),
                  onPressed: widget.onClose,
                ),
                Expanded(
                  child: Text(
                    widget.existingQuestion == null
                        ? 'Create Question'
                        : 'Edit Question',
                    style: TextStyle(
                      color: AppColor.foreground(context),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                if (_isSaving)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  TextButton(
                    onPressed: _save,
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // ---- Form body ----
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                // Topic selector
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColor.background(context),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: AppElevation.soft(context),
                        ),
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedTopicId,
                          decoration: InputDecoration(
                            labelText: 'Topic',
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppColor.primary(context),
                                width: 2,
                              ),
                            ),
                          ),
                          items: topics
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(t.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedTopicId = v),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: _createTopic,
                      icon: const Icon(Icons.add),
                      tooltip: 'Create topic',
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Question text
                Container(
                  decoration: BoxDecoration(
                    color: AppColor.background(context),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppElevation.soft(context),
                  ),
                  child: TextFormField(
                    controller: _textController,
                    maxLines: 4,
                    minLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Question Text',
                      alignLabelWithHint: true,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: AppColor.primary(context),
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Question text required'
                        : null,
                  ),
                ),
                const SizedBox(height: 32),

                Text(
                  'Options',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColor.foreground(context),
                  ),
                ),
                Text(
                  'Tap the circle to mark the correct answer',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColor.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 16),

                for (var i = 0; i < 5; i++) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: GestureDetector(
                          onTap: () => setState(() => _correctIndex = i),
                          child: Icon(
                            i == _correctIndex
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: i == _correctIndex
                                ? Colors.green
                                : AppColor.primary(context),
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: i == _correctIndex
                                ? Colors.green.withValues(alpha: 0.15)
                                : AppColor.background(context),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: AppElevation.soft(context),
                          ),
                          child: TextFormField(
                            controller: _optionControllers[i],
                            decoration: InputDecoration(
                              labelText:
                                  'Option ${String.fromCharCode(65 + i)}',
                              filled: false,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: i == _correctIndex
                                      ? Colors.green
                                      : AppColor.primary(context),
                                  width: 2,
                                ),
                              ),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Thin Scaffold wrapper for route-based usage (backward compat).
class QuestionEditorScreen extends StatelessWidget {
  final String classroomId;
  final QuestionModel? existingQuestion;

  const QuestionEditorScreen({
    super.key,
    required this.classroomId,
    this.existingQuestion,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: QuestionEditorView(
        classroomId: classroomId,
        existingQuestion: existingQuestion,
        onClose: () => context.pop(),
        onSaveSuccess: () => context.pop(),
      ),
    );
  }
}
