import '../core/widgets/floating_icon_button.dart';
import '../core/widgets/app_field.dart';
import '../core/widgets/quizzie_bg.dart';
import '../core/widgets/glass_border.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/app_colors.dart';
import '../core/widgets/app_dialog.dart';
import '../core/widgets/app_notification.dart';
import '../data/models/question.dart';
import '../features/classrooms/question_bank_notifier.dart';

import 'question_editor.dart';

class QuestionBankScreen extends ConsumerStatefulWidget {
  final String classroomId;
  const QuestionBankScreen({super.key, required this.classroomId});

  @override
  ConsumerState<QuestionBankScreen> createState() => _QuestionBankScreenState();
}

class _QuestionBankScreenState extends ConsumerState<QuestionBankScreen>
    with TickerProviderStateMixin {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedTopicId; // null = All
  final _questionOrder = QuestionBankOrder();

  // Scroll / FAB state
  bool _isFabVisible = true;
  bool _isScrollingDown = false;
  bool _showBackToTop = false;
  final ScrollController _scrollController = ScrollController();

  // Inline editor state
  late final AnimationController _editorController;
  final GlobalKey _newQFabKey = GlobalKey();
  Rect? _editorStartRect;
  bool _isEditorOpen = false;
  QuestionModel? _editingQuestion;

  // Entrance animation
  late final AnimationController _entranceController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });

    _editorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOut),
    );

    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _entranceController.forward();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _editorController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  // Matches ClassroomDetailScreen pattern — uses notification.scrollDelta
  // instead of tracking maxScrollExtent manually.
  bool _handleScroll(ScrollNotification notification) {
    if (_isEditorOpen) return false;
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta;
      if (delta != null && delta != 0) {
        if (delta > 0 && !_isScrollingDown) {
          setState(() {
            _isScrollingDown = true;
            _isFabVisible = false;
          });
        } else if (delta < 0 && _isScrollingDown) {
          setState(() {
            _isScrollingDown = false;
            _isFabVisible = true;
          });
        }
      }

      final shouldShowTop = notification.metrics.pixels > 120;
      if (shouldShowTop != _showBackToTop) {
        setState(() => _showBackToTop = shouldShowTop);
      }
    }
    return false;
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  // ---- Editor open / close ----

  void _openEditor({QuestionModel? question}) {
    // Capture the *visible* 40x40 FAB circle (not the 64x64 tap target),
    // so the overlay starts from the same size the user sees.
    final fabBox = _newQFabKey.currentContext?.findRenderObject() as RenderBox?;
    if (fabBox != null && fabBox.hasSize) {
      final fabRect = fabBox.localToGlobal(Offset.zero) & fabBox.size;
      const innerSize = 40.0;
      final offset = (fabRect.width - innerSize) / 2;
      _editorStartRect = Rect.fromLTWH(
        fabRect.left + offset,
        fabRect.top + offset,
        innerSize,
        innerSize,
      );
    }
    setState(() {
      _editingQuestion = question;
      _isEditorOpen = true;
    });
    _editorController.forward(from: 0);
  }

  void _closeEditor() {
    _editorController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _isEditorOpen = false;
          _editingQuestion = null;
        });
      }
    });
  }

  Future<void> _confirmDelete(QuestionModel q) async {
    await AppDialog.show<void>(
      context: context,
      title: 'Deactivate question',
      content: Text(
        'Deactivate this question? Existing quiz results will be preserved.',
        style: TextStyle(
          fontSize: 15,
          color: AppColor.textSecondary(context),
          height: 1.5,
        ),
      ),
      confirmText: 'Deactivate',
      onConfirm: () async {
        try {
          await ref
              .read(questionBankProvider(widget.classroomId).notifier)
              .deleteQuestion(q);
          if (!mounted) return;
          AppNotification.show(
            context,
            message: 'Question deactivated.',
            type: AppNotificationType.success,
          );
        } catch (e) {
          if (context.mounted) {
            AppNotification.show(
              context,
              message: 'Failed to deactivate: $e',
              type: AppNotificationType.error,
            );
          }
          throw Exception('Failed');
        }
      },
    );
  }

  // ---- Editor overlay ----

  Widget _buildEditorOverlay() {
    final screenSize = MediaQuery.of(context).size;
    final fullRect = Rect.fromLTWH(0, 0, screenSize.width, screenSize.height);
    final startRect =
        _editorStartRect ??
        Rect.fromLTWH(
          screenSize.width - 24 - 40,
          screenSize.height - 24 - 40,
          40,
          40,
        );

    return AnimatedBuilder(
      animation: _editorController,
      builder: (context, _) {
        final rawT = _editorController.value;
        final t = Curves.easeOutCubic.transform(rawT);
        final rect = Rect.lerp(startRect, fullRect, t)!;
        final radius = 20.0 * (1 - t);

        return Positioned.fromRect(
          rect: rect,
          child: Material(
            color: AppColor.background(context),
            elevation: 6 * (1 - t),
            borderRadius: BorderRadius.circular(radius),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Editor laid out at full size, clipped by growing material.
                OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: screenSize.width,
                  maxWidth: screenSize.width,
                  minHeight: screenSize.height,
                  maxHeight: screenSize.height,
                  child: QuestionEditorView(
                    classroomId: widget.classroomId,
                    existingQuestion: _editingQuestion,
                    onClose: _closeEditor,
                    onSaveSuccess: _closeEditor,
                  ),
                ),
                // FAB-look overlay — primary circle + icon fading out fast.
                IgnorePointer(
                  ignoring: rawT > 0.5,
                  child: Container(
                    color: AppColor.primary(context)
                        .withValues(alpha: (1 - rawT * 2).clamp(0.0, 1.0)),
                    child: Center(
                      child: Opacity(
                        opacity: (1 - rawT * 2).clamp(0.0, 1.0),
                        child: Icon(
                          _editingQuestion != null ? Icons.edit : Icons.add,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(questionBankProvider(widget.classroomId));

    return Stack(
      children: [
        // Scaffold + entrance slide-up
        FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Scaffold(
              backgroundColor: AppColor.background(context),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  SafeArea(
                    child: state.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(
                        child: Text(
                          'Error: $e',
                          style: TextStyle(color: AppColor.foreground(context)),
                        ),
                      ),
                      data: (data) {
                        final filteredQuestions = _questionOrder
                            .apply(data.questions)
                            .where((q) {
                              final matchesTopic =
                                  _selectedTopicId == null ||
                                  q.topicId == _selectedTopicId;
                              final matchesSearch =
                                  _searchQuery.isEmpty ||
                                  q.text.toLowerCase().contains(_searchQuery);
                              return matchesTopic && matchesSearch;
                            })
                            .toList();

                        return NotificationListener<ScrollNotification>(
                          onNotification: _handleScroll,
                          child: Stack(
                            children: [
                              CustomScrollView(
                                controller: _scrollController,
                                slivers: [
                                  const SliverToBoxAdapter(
                                    child: SizedBox(height: 64),
                                  ),
                                  // Topic filter chips
                                  SliverToBoxAdapter(
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                      ),
                                      child: Row(
                                        children: [
                                          _buildTopicChip(context, 'All', null),
                                          ...data.topics.map(
                                            (t) => _buildTopicChip(
                                              context,
                                              t.name,
                                              t.id,
                                            ),
                                          ),
                                          GlassBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            child: ActionChip(
                                              avatar: Icon(
                                                Icons.add,
                                                size: 16,
                                                color: AppColor.primary(
                                                  context,
                                                ),
                                              ),
                                              label: Text(
                                                'New Topic',
                                                style: TextStyle(
                                                  color: AppColor.primary(
                                                    context,
                                                  ),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              backgroundColor:
                                                  Colors.transparent,
                                              side: const BorderSide(
                                                color: Colors.transparent,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              onPressed: () async {
                                                final formKey =
                                                    GlobalKey<FormState>();
                                                var name = '';
                                                final saved =
                                                    await AppDialog.show<
                                                      String
                                                    >(
                                                      context: context,
                                                      title: 'New Topic',
                                                      formKey: formKey,
                                                      content: AppField(
                                                        child: TextFormField(
                                                          autofocus: true,
                                                          decoration:
                                                              AppField.decoration(
                                                                context,
                                                                labelText: "Topic Name",
                                                              ),
                                                          onChanged: (v) =>
                                                              name = v,
                                                          validator: (v) =>
                                                              v == null ||
                                                                  v
                                                                      .trim()
                                                                      .isEmpty
                                                              ? 'Required'
                                                              : null,
                                                        ),
                                                      ),
                                                      confirmText: 'Add',
                                                      onConfirm: () async =>
                                                          name.trim(),
                                                    );
                                                if (saved != null && mounted) {
                                                  await ref
                                                      .read(
                                                        questionBankProvider(
                                                          widget.classroomId,
                                                        ).notifier,
                                                      )
                                                      .addTopic(saved);
                                                }
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 24),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Question list
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(
                                      24,
                                      16,
                                      24,
                                      120,
                                    ),
                                    sliver: filteredQuestions.isEmpty
                                        ? SliverFillRemaining(
                                            child: Center(
                                              child: Text(
                                                data.questions.isEmpty
                                                    ? 'Your Question Bank is empty.'
                                                          '\nTap + to get started.'
                                                    : 'No questions match your filter.',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: AppColor.textSecondary(
                                                    context,
                                                  ),
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                          )
                                        : _AnimatedQuestionSliverList(
                                            questions: filteredQuestions,
                                            itemBuilder: (context, q, animation) {
                                              final topic = data.topics
                                                  .where(
                                                    (t) => t.id == q.topicId,
                                                  )
                                                  .firstOrNull;
                                              return SizeTransition(
                                                sizeFactor: animation,
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: 16,
                                                      ),
                                                  child: _QuestionCard(
                                                    question: q,
                                                    topicName:
                                                        topic?.name ??
                                                        'Uncategorized',
                                                    onToggleStatus: (val) => ref
                                                        .read(
                                                          questionBankProvider(
                                                            widget.classroomId,
                                                          ).notifier,
                                                        )
                                                        .toggleStatus(q, val),
                                                    onEdit: () => _openEditor(
                                                      question: q,
                                                    ),
                                                    onDelete: () =>
                                                        _confirmDelete(q),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                  ),
                                ],
                              ),

                              // ---- FABs (same workflow as details screen) ----
                              // New Question FAB — hides when scrolling down,
                              // slides up above Back-to-Top when that's visible.
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeInOutCubic,
                                bottom: !_isFabVisible
                                    ? -80
                                    : (_showBackToTop ? 100 : 24),
                                right: 24,
                                child: IgnorePointer(
                                  ignoring: !_isFabVisible || _isEditorOpen,
                                  child: AnimatedOpacity(
                                    opacity: (_isFabVisible && !_isEditorOpen)
                                        ? 1
                                        : 0,
                                    duration: Duration(
                                      milliseconds: _isEditorOpen ? 0 : 250,
                                    ),
                                    child: AnimatedScale(
                                      scale: (_isFabVisible && !_isEditorOpen)
                                          ? 1
                                          : 0,
                                      duration: Duration(
                                        milliseconds: _isEditorOpen ? 0 : 250,
                                      ),
                                      child: GlassFab(
                                        key: _newQFabKey,
                                        onPressed: () => _openEditor(),
                                        backgroundColor: AppColor.primary(
                                          context,
                                        ),
                                        foregroundColor: Colors.white,
                                        tooltip: 'New Question',
                                        icon: Icons.add,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Back to Top FAB — appears after 120px, hides when
                              // editor is open.
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeInOutCubic,
                                bottom: _showBackToTop ? 24 : -80,
                                right: 24,
                                child: IgnorePointer(
                                  ignoring: !_showBackToTop || _isEditorOpen,
                                  child: AnimatedOpacity(
                                    opacity: (_showBackToTop && !_isEditorOpen)
                                        ? 1
                                        : 0,
                                    duration: const Duration(milliseconds: 250),
                                    child: AnimatedScale(
                                      scale: (_showBackToTop && !_isEditorOpen)
                                          ? 1
                                          : 0,
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      child: GlassFab(
                                        onPressed: _scrollToTop,
                                        backgroundColor:
                                            AppColor.cardBackground(context),
                                        foregroundColor: AppColor.primary(
                                          context,
                                        ),
                                        tooltip: 'Back to top',
                                        icon: Icons.arrow_upward_rounded,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    child: SafeArea(
                      right: false,
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: FloatingIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Editor overlay lives OUTSIDE the entrance animation so it isn't
        // affected by the slide/fade on first load.
        if (_isEditorOpen) _buildEditorOverlay(),
      ],
    );
  }

  Future<void> _renameTopic(String id, String currentName) async {
    var name = currentName;
    final formKey = GlobalKey<FormState>();
    final saved = await AppDialog.show<String>(
      context: context,
      title: 'Edit topic',
      formKey: formKey,
      content: AppField(
        child: TextFormField(
          initialValue: currentName,
          autofocus: true,
          maxLength: 50,
          decoration: AppField.decoration(context, labelText: "Topic Name"),
          onChanged: (value) => name = value,
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Required' : null,
        ),
      ),
      confirmText: 'Update',
      onConfirm: () async => name.trim(),
    );
    if (saved == null || saved == currentName || !mounted) return;
    try {
      await ref
          .read(questionBankProvider(widget.classroomId).notifier)
          .renameTopic(id, saved);
    } catch (e) {
      if (!mounted) return;
      AppNotification.show(
        context,
        message: 'Failed to update topic: $e',
        type: AppNotificationType.error,
      );
    }
  }

  Widget _buildTopicChip(BuildContext context, String label, String? topicId) {
    final isSelected = _selectedTopicId == topicId;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onLongPress: topicId == null
            ? null
            : () => _renameTopic(topicId, label),
        child: GlassBorder(
          borderRadius: BorderRadius.circular(20),
          color: isSelected ? AppColor.primary(context) : AppColor.glassSurface(context),
          child: ChoiceChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (val) =>
                setState(() => _selectedTopicId = val ? topicId : null),
            selectedColor: AppColor.primary(context),
            backgroundColor: Colors.transparent,
            labelStyle: TextStyle(
              color: isSelected
                  ? Colors.white
                  : AppColor.textSecondary(context),
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
            side: const BorderSide(color: Colors.transparent),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            showCheckmark: false,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Question card
// ---------------------------------------------------------------------------

class _QuestionCard extends StatelessWidget {
  final QuestionModel question;
  final String topicName;
  final ValueChanged<bool> onToggleStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _QuestionCard({
    required this.question,
    required this.topicName,
    required this.onToggleStatus,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = question.status == 'active';

    return QuizzieBg(
      padding: const EdgeInsets.all(16),
      variant: true,
      variation: QuizzieBgVariation.subtle,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tags + overflow menu
          Row(
            children: [
              _buildTag(context, topicName, isPrimary: true),
              const SizedBox(width: 8),
              _buildTag(
                context,
                isActive ? 'Active' : 'Draft',
                isDraft: !isActive,
              ),
              const Spacer(),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: AppColor.textSecondary(context),
                ),
                onSelected: (action) {
                  if (action == 'edit') onEdit();
                  if (action == 'delete') onDelete();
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
                          style: TextStyle(color: AppColor.primary(context)),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: const [
                        Icon(Icons.delete_outline, size: 18, color: Colors.red),
                        SizedBox(width: 12),
                        Text('Deactivate', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Question text
          Text(
            question.text,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColor.foreground(context),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // Options grid
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: List.generate(question.options.length, (index) {
                  final isCorrect = index == question.correctIndex;
                  return SizedBox(
                    width: itemWidth,
                    child: GlassBorder(
                      borderRadius: BorderRadius.circular(10),
                      color: isCorrect
                          ? Colors.green.withValues(alpha: 0.15)
                          : AppColor.primaryLight(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isCorrect
                              ? Colors.green.withValues(alpha: 0.15)
                              : AppColor.primaryLight(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: isCorrect
                                    ? Colors.green
                                    : AppColor.primary(context),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  String.fromCharCode(65 + index),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                question.options[index],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isCorrect
                                      ? Colors.green.shade800
                                      : AppColor.foreground(context),
                                  fontWeight: isCorrect
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (isCorrect)
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 18,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),

          const SizedBox(height: 12),

          // Footer
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Spacer(),
              Text(
                isActive ? 'Active' : 'Inactive',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isActive
                      ? AppColor.primary(context)
                      : AppColor.textSecondary(context),
                ),
              ),
              const SizedBox(width: 8),
              GlassBorder(
                borderRadius: BorderRadius.circular(24),
                child: Switch(
                  value: isActive,
                  onChanged: onToggleStatus,
                  activeThumbColor: Colors.green,
                  inactiveThumbColor: Colors.grey,
                  inactiveTrackColor: Colors.grey.withValues(alpha: 0.35),
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(
    BuildContext context,
    String text, {
    bool isPrimary = false,
    bool isDraft = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isPrimary
            ? AppColor.primaryLight(context)
            : isDraft
            ? Colors.orange.withValues(alpha: 0.1)
            : Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isPrimary
              ? AppColor.primary(context)
              : isDraft
              ? Colors.orange.shade800
              : Colors.green.shade800,
        ),
      ),
    );
  }
}

class QuestionBankOrder {
  final _positions = <String, int>{};

  List<QuestionModel> apply(List<QuestionModel> questions) {
    if (_positions.isEmpty) {
      final initial = [...questions]
        ..sort((a, b) {
          final status = (a.status == 'active' ? 0 : 1).compareTo(
            b.status == 'active' ? 0 : 1,
          );
          return status != 0 ? status : b.createdAt.compareTo(a.createdAt);
        });
      for (final question in initial) {
        _positions[question.id] = _positions.length;
      }
    }
    for (final question in questions) {
      _positions.putIfAbsent(question.id, () => _positions.length);
    }
    return [...questions]
      ..sort((a, b) => _positions[a.id]!.compareTo(_positions[b.id]!));
  }
}

class _AnimatedQuestionSliverList extends StatefulWidget {
  const _AnimatedQuestionSliverList({
    required this.questions,
    required this.itemBuilder,
  });

  final List<QuestionModel> questions;
  final Widget Function(BuildContext, QuestionModel, Animation<double>)
  itemBuilder;

  @override
  State<_AnimatedQuestionSliverList> createState() =>
      _AnimatedQuestionSliverListState();
}

class _AnimatedQuestionSliverListState
    extends State<_AnimatedQuestionSliverList> {
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();
  late List<QuestionModel> _questions;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    _questions = List.of(widget.questions);
  }

  @override
  void didUpdateWidget(covariant _AnimatedQuestionSliverList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sameIds(oldWidget.questions, widget.questions)) {
      _questions = List.of(widget.questions);
      return;
    }
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) _syncItems();
    });
  }

  bool _sameIds(List<QuestionModel> a, List<QuestionModel> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  void _syncItems() {
    final target = widget.questions;
    final targetIds = target.map((q) => q.id).toSet();
    for (var i = _questions.length - 1; i >= 0; i--) {
      if (targetIds.contains(_questions[i].id)) continue;
      final removed = _questions.removeAt(i);
      _listKey.currentState?.removeItem(
        i,
        (context, animation) => widget.itemBuilder(context, removed, animation),
        duration: const Duration(milliseconds: 250),
      );
    }
    for (var i = 0; i < target.length; i++) {
      if (i < _questions.length && _questions[i].id == target[i].id) {
        _questions[i] = target[i];
        continue;
      }
      final existing = _questions.indexWhere((q) => q.id == target[i].id);
      if (existing >= 0) {
        final moved = _questions.removeAt(existing);
        _listKey.currentState?.removeItem(
          existing,
          (context, animation) => widget.itemBuilder(context, moved, animation),
          duration: const Duration(milliseconds: 180),
        );
      }
      _questions.insert(i, target[i]);
      _listKey.currentState?.insertItem(
        i,
        duration: const Duration(milliseconds: 250),
      );
    }
    if (_questions.length > target.length) {
      _questions.removeRange(target.length, _questions.length);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => SliverAnimatedList(
    key: _listKey,
    initialItemCount: _questions.length,
    itemBuilder: (context, index, animation) =>
        widget.itemBuilder(context, _questions[index], animation),
  );
}

// ---------------------------------------------------------------------------
// Small FAB (matches classroom detail screen: 64 outer / 40 inner / icon 24)
// ---------------------------------------------------------------------------
