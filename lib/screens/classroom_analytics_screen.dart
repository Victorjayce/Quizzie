import 'package:quizzie/core/widgets/app_button.dart';

import '../core/widgets/quizzie_bg.dart';
import '../core/widgets/quizzie_avatar.dart';
import '../core/widgets/floating_icon_button.dart';
import '../core/widgets/glass_border.dart';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quizzie/core/widgets/analytics_skeleton.dart';

import '../app/app_colors.dart';
import '../data/models/classroom_analytics.dart';
import '../features/classrooms/analytics_mock_data_actions.dart';
import '../features/classrooms/analytics_notifier.dart';

class ClassroomAnalyticsScreen extends ConsumerStatefulWidget {
  const ClassroomAnalyticsScreen({super.key, required this.classroomId});
  final String classroomId;

  @override
  ConsumerState<ClassroomAnalyticsScreen> createState() =>
      _ClassroomAnalyticsScreenState();
}

class _ClassroomAnalyticsScreenState
    extends ConsumerState<ClassroomAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  final _searchController = TextEditingController();
  String _searchQuery = '';
  _StudentSort _sortBy = _StudentSort.averageDesc;

  @override
  void initState() {
    super.initState();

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

    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });

    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _entranceController.forward();
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final analytics = ref.watch(classroomAnalyticsProvider(widget.classroomId));
    final notifier = ref.read(
      classroomAnalyticsProvider(widget.classroomId).notifier,
    );

    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: analytics.when(
                  loading: () => ClassroomAnalyticsSkeleton(),
                  error: (e, _) =>
                      _ErrorState(error: e, onRetry: notifier.refresh),
                  data: (data) => _buildBody(context, data, notifier),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FloatingIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () => context.pop(),
                    ),
                    FloatingIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Refresh',
                      onPressed: analytics.isLoading ? null : notifier.refresh,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ClassroomAnalyticsModel data,
    dynamic notifier,
  ) {
    final students = _filteredStudents(data.students);
    final mean = _meanAccuracy(data.students);
    final lowMastery = _lowMasteryCount(data.students);

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverRefreshControl(
          onRefresh: notifier.refresh,
          builder:
              (
                context,
                refreshState,
                pulledExtent,
                refreshTriggerPullDistance,
                refreshIndicatorExtent,
              ) {
                final progress = (pulledExtent / refreshTriggerPullDistance)
                    .clamp(0.0, 1.0)
                    .toDouble();
                final isRefreshing =
                    refreshState == RefreshIndicatorMode.refresh;
                return SizedBox(
                  height: pulledExtent,
                  child: Center(
                    child: Opacity(
                      opacity: progress,
                      child: SizedBox.square(
                        dimension: 22,
                        child: isRefreshing
                            ? const CircularProgressIndicator(strokeWidth: 2)
                            : CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 2,
                              ),
                      ),
                    ),
                  ),
                );
              },
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 64, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.quiz_outlined,
                      label: 'ENDED QUIZZES',
                      value: '${data.totalEndedQuizzes}',
                      subtitle: 'Across this classroom',
                      iconColor: AppColor.primary(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.groups_2_outlined,
                      label: 'ACTIVE STUDENTS',
                      value: '${data.totalActiveStudents}',
                      subtitle: 'With quiz attempts',
                      iconColor: AppColor.primary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.trending_up_rounded,
                      label: 'MEAN ACCURACY',
                      value: mean,
                      subtitle: 'Class-wide average',
                      iconColor: AppColor.primary(context),
                      valueColor: Colors.green.shade700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.warning_amber_rounded,
                      label: 'LOW MASTERY',
                      value: '$lowMastery',
                      subtitle: '<50% accuracy',
                      iconColor: Colors.red.shade600,
                      valueColor: Colors.red.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              _SectionHeader(
                icon: Icons.local_fire_department_rounded,
                title: 'Hardest Questions',
                subtitle:
                    '${data.hardestQuestions.length} flagged by low accuracy',
                badge: data.hardestQuestions.isEmpty
                    ? null
                    : '${data.hardestQuestions.length} Flagged',
              ),
              const SizedBox(height: 12),
            ]),
          ),
        ),
        if (data.hardestQuestions.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: _EmptySection(
                message: 'Question difficulty will appear after quiz attempts.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _HardQuestionCard(
                    rank: index + 1,
                    question: data.hardestQuestions[index],
                    onEditTap: () => AnalyticsMockDataActions.editQuestion(
                      context,
                      ref,
                      widget.classroomId,
                      data.hardestQuestions[index],
                    ),
                  ),
                ),
                childCount: data.hardestQuestions.length,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _SectionHeader(
                icon: Icons.groups_rounded,
                title: 'Student Performance',
                subtitle: '${data.students.length} students · tap to expand',
              ),
              const SizedBox(height: 12),
              if (data.students.isNotEmpty) ...[
                _SearchSortBar(
                  controller: _searchController,
                  sortBy: _sortBy,
                  onSortChanged: (v) => setState(() => _sortBy = v),
                ),
                const SizedBox(height: 12),
              ],
            ]),
          ),
        ),
        if (data.students.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: _EmptySection(
                message:
                    'Student results will appear after quizzes are completed.',
              ),
            ),
          )
        else if (students.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: _EmptySection(message: 'No students match your search.'),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final student = students[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _StudentCard(
                    student: student,
                    onEditTap: () => AnalyticsMockDataActions.editStudent(
                      context,
                      ref,
                      widget.classroomId,
                      student,
                    ),
                  ),
                );
              }, childCount: students.length),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }

  // ---- Helpers ----

  List<StudentHistoryModel> _filteredStudents(List<StudentHistoryModel> all) {
    final filtered = all.where((s) {
      if (_searchQuery.isEmpty) return true;
      return s.userName.toLowerCase().contains(_searchQuery);
    }).toList();

    switch (_sortBy) {
      case _StudentSort.averageDesc:
        filtered.sort((a, b) {
          final aAvg = a.averagePercent ?? -1;
          final bAvg = b.averagePercent ?? -1;
          return bAvg.compareTo(aAvg);
        });
        break;
      case _StudentSort.nameAsc:
        filtered.sort(
          (a, b) =>
              a.userName.toLowerCase().compareTo(b.userName.toLowerCase()),
        );
        break;
    }
    return filtered;
  }

  String _meanAccuracy(List<StudentHistoryModel> students) {
    final valid = students
        .map((s) => s.averagePercent)
        .whereType<int>()
        .toList();
    if (valid.isEmpty) return '—';
    final avg = valid.reduce((a, b) => a + b) / valid.length;
    return '${avg.toStringAsFixed(1)}%';
  }

  int _lowMasteryCount(List<StudentHistoryModel> students) {
    return students
        .where((s) => s.averagePercent != null && s.averagePercent! < 50)
        .length;
  }
}

enum _StudentSort { averageDesc, nameAsc }

// ---------------------------------------------------------------------------
// Metric card
// ---------------------------------------------------------------------------

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color iconColor;
  final Color? valueColor;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.iconColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: QuizzieBg(
        variant: true,
        padding: const EdgeInsets.all(14),
        variation: QuizzieBgVariation.subtle,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColor.textSecondary(context),
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: iconColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: valueColor ?? AppColor.foreground(context),
                height: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: AppColor.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section header
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          GlassBorder(
            borderRadius: BorderRadius.circular(10),
            color: AppColor.primaryLight(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColor.primaryLight(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColor.primary(context)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColor.foreground(context),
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
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.red.shade600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Hardest question card
// ---------------------------------------------------------------------------

class _HardQuestionCard extends StatelessWidget {
  final int rank;
  final HardestQuestionModel question;
  final VoidCallback onEditTap;

  const _HardQuestionCard({
    required this.rank,
    required this.question,
    required this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final answered = question.timesAnswered;
    final correct = question.timesCorrect;
    final correctRate = answered == 0 ? 0.0 : correct / answered;
    final wrongCount = answered - correct;
    final wrongPct = (1 - correctRate) * 100;
    final (accuracyColor, accuracyBg) = _accuracyColors(
      question.percentCorrect.round(),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: QuizzieBg(
        variant: true,
        variation: QuizzieBgVariation.subtle,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColor.primaryLight(context),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      rank.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColor.primary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      question.questionText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: AppColor.foreground(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accuracyBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${question.percentCorrect.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: accuracyColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Stats row
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Shown',
                      value: '${question.timesShown}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniStat(label: 'Answered', value: '$answered'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniStat(
                      label: 'Correct',
                      value: '$correct',
                      color: Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            ),

            // Accuracy distribution
            if (answered > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Accuracy distribution',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColor.textSecondary(context),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$correct/$answered',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColor.foreground(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: correctRate,
                        minHeight: 8,
                        backgroundColor: Colors.red.shade600.withValues(
                          alpha: 0.15,
                        ),
                        color: accuracyColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$wrongCount Incorrect (${wrongPct.toStringAsFixed(1)}%)',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.red.shade600,
                      ),
                    ),
                  ],
                ),
              ),

            // Footer (appeared in + edit)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(
                children: [
                  if (question.appearedInQuizIds.isNotEmpty) ...[
                    Icon(
                      Icons.quiz_outlined,
                      size: 12,
                      color: AppColor.textSecondary(context),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Appeared in ${question.appearedInQuizIds.length} '
                      '${question.appearedInQuizIds.length == 1 ? 'quiz' : 'quizzes'}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColor.textSecondary(context),
                      ),
                    ),
                  ],
                  const Spacer(),
                  GestureDetector(
                    onTap: onEditTap,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppColor.textSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _MiniStat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return QuizzieBg(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      variation: QuizzieBgVariation.subtle,
      mode: QuizzieBgMode.nodoodle,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color ?? AppColor.foreground(context),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: AppColor.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Search + sort bar
// ---------------------------------------------------------------------------

class _SearchSortBar extends StatelessWidget {
  final TextEditingController controller;
  final _StudentSort sortBy;
  final ValueChanged<_StudentSort> onSortChanged;

  const _SearchSortBar({
    required this.controller,
    required this.sortBy,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 44,
            child: QuizzieBg(
              variation: QuizzieBgVariation.subtle,
              mode: QuizzieBgMode.nodoodle,
              borderRadius: BorderRadius.circular(12),
              child: TextField(
                controller: controller,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColor.foreground(context),
                ),
                decoration: InputDecoration(
                  hintText: 'Search student…',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: AppColor.textSecondary(context),
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColor.textSecondary(context),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () {
            final next = sortBy == _StudentSort.averageDesc
                ? _StudentSort.nameAsc
                : _StudentSort.averageDesc;
            onSortChanged(next);
          },
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColor.primaryLight(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  sortBy == _StudentSort.averageDesc
                      ? Icons.trending_up_rounded
                      : Icons.sort_by_alpha_rounded,
                  size: 16,
                  color: AppColor.primary(context),
                ),
                const SizedBox(width: 6),
                Text(
                  sortBy == _StudentSort.averageDesc ? 'Avg %' : 'Name',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColor.primary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Student card
// ---------------------------------------------------------------------------

class _StudentCard extends StatelessWidget {
  final StudentHistoryModel student;
  final VoidCallback onEditTap;

  const _StudentCard({required this.student, required this.onEditTap});

  @override
  Widget build(BuildContext context) {
    final (avgColor, avgBg) = _accuracyColors(student.averagePercent);

    return QuizzieBg(
      variation: QuizzieBgVariation.subtle,
      variant: true,
      borderRadius: BorderRadius.circular(16),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: Stack(
            children: [
              QuizzieAvatar(
                name: student.userName,
                imageUrl: student.pfpUrl,
                radius: 22,
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: GestureDetector(
                  onTap: onEditTap,
                  child: GlassBorder(
                    shape: BoxShape.circle,
                    color: AppColor.glassSurface(context),
                    child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 10,
                      color: AppColor.textSecondary(context),
                    ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  student.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColor.foreground(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: avgBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  student.averagePercent == null
                      ? '—'
                      : '${student.averagePercent}% Avg',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: avgColor,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: _SmallStatChip(
                    label: 'Quizzes',
                    value: '${student.quizzesTaken}',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _SmallStatChip(
                    label: 'Best',
                    value: _formatPercent(student.bestPercent),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _SmallStatChip(
                    label: 'Worst',
                    value: _formatPercent(student.worstPercent),
                  ),
                ),
              ],
            ),
          ),
          children: [
            if (student.attempts.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'No attempt details in this sample.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColor.textSecondary(context),
                    ),
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Row(
                  children: [
                    Text(
                      'Recent Quiz Attempts',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColor.foreground(context),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${student.attempts.length} total',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColor.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              ...student.attempts.map((a) => _AttemptRow(attempt: a)),
            ],
          ],
        ),
      ),
    );
  }
}

class _SmallStatChip extends StatelessWidget {
  final String label;
  final String value;

  const _SmallStatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return QuizzieBg(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      variation: QuizzieBgVariation.subtle,
      mode: QuizzieBgMode.nodoodle,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColor.foreground(context),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: AppColor.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttemptRow extends StatelessWidget {
  final QuizAttemptModel attempt;

  const _AttemptRow({required this.attempt});

  @override
  Widget build(BuildContext context) {
    final (scoreColor, scoreBg) = _accuracyColors(attempt.percent);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: QuizzieBg(
        padding: const EdgeInsets.all(10),
        variation: QuizzieBgVariation.subtle,
        variant: true,
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppColor.primaryLight(context),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                attempt.quizType,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppColor.primary(context),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attempt.quizTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColor.foreground(context),
                    ),
                  ),
                  Text(
                    '${attempt.score}/${attempt.total} · '
                    '${attempt.endedAt == null ? 'Date unavailable' : _formatDate(attempt.endedAt!)}',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColor.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: scoreBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${attempt.percent}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: scoreColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty + error states
// ---------------------------------------------------------------------------

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: QuizzieBg(
        padding: const EdgeInsets.all(18),
        variation: QuizzieBgVariation.subtle,
        variant: true,
        borderRadius: BorderRadius.circular(16),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 13,
            color: AppColor.textSecondary(context),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});
  final Object error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 44,
              color: AppColor.primary(context),
            ),
            const SizedBox(height: 12),
            Text(
              'Could not load analytics',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColor.foreground(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColor.textSecondary(context)),
            ),
            const SizedBox(height: 14),
            AppButton.filled(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared helpers
// ---------------------------------------------------------------------------

/// Returns a `(foreground, background)` pair for accuracy-based coloring.
/// `null` values (unknown) get a neutral grey.
(Color, Color) _accuracyColors(int? percent) {
  if (percent == null) {
    return (Colors.grey.shade600, Colors.grey.withValues(alpha: 0.1));
  }
  if (percent >= 75) {
    return (Colors.green.shade700, Colors.green.withValues(alpha: 0.1));
  }
  if (percent >= 50) {
    return (Colors.orange.shade800, Colors.orange.withValues(alpha: 0.1));
  }
  return (Colors.red.shade600, Colors.red.withValues(alpha: 0.1));
}

String _formatPercent(int? value) => value == null ? '—' : '$value%';

String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
