import 'package:quizzie/core/widgets/app_button.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';

enum ClassroomToolMockupType { questionBank, createQuestion, analytics }

class ClassroomToolMockupScreen extends StatelessWidget {
  final ClassroomToolMockupType type;

  const ClassroomToolMockupScreen({super.key, required this.type});

  String get _title => switch (type) {
    ClassroomToolMockupType.questionBank => 'Question Bank',
    ClassroomToolMockupType.createQuestion => 'Create New Question',
    ClassroomToolMockupType.analytics => 'Class Analytics',
  };

  String get _description => switch (type) {
    ClassroomToolMockupType.questionBank =>
      'Browse and organize questions for classroom quizzes.',
    ClassroomToolMockupType.createQuestion =>
      'Draft a question and its answer options.',
    ClassroomToolMockupType.analytics =>
      'Review participation and quiz performance.',
  };

  IconData get _icon => switch (type) {
    ClassroomToolMockupType.questionBank => Icons.library_books_outlined,
    ClassroomToolMockupType.createQuestion => Icons.add_circle_outline_rounded,
    ClassroomToolMockupType.analytics => Icons.analytics_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background(context),
      appBar: AppBar(
        backgroundColor: AppColor.background(context),
        title: Text(
          _title,
          style: TextStyle(
            color: AppColor.foreground(context),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColor.primaryLight(context),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(_icon, color: AppColor.primary(context), size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColor.foreground(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _description,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColor.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColor.cardBackground(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColor.border(context)),
            ),
            child: Text(
              'UI MOCKUP · NO DATA IS SAVED',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColor.textSecondary(context),
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildMockup(context),
        ],
      ),
    );
  }

  Widget _buildMockup(BuildContext context) => switch (type) {
    ClassroomToolMockupType.questionBank => _questionBank(context),
    ClassroomToolMockupType.createQuestion => _createQuestion(context),
    ClassroomToolMockupType.analytics => _analytics(context),
  };

  Widget _questionBank(BuildContext context) {
    final questions = [
      (
        'Which process do plants use to make food?',
        'Biology · Multiple choice',
      ),
      ('Solve for x: 3x + 4 = 19', 'Mathematics · Short answer'),
      ('What is the capital of Ghana?', 'Geography · Multiple choice'),
    ];

    return Column(
      children: [
        TextField(
          enabled: false,
          decoration: InputDecoration(
            hintText: 'Search questions',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: AppColor.cardBackground(context),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColor.border(context)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final question in questions)
          _MockCard(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              title: Text(
                question.$1,
                style: TextStyle(
                  color: AppColor.foreground(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(question.$2),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: AppColor.textSecondary(context),
              ),
            ),
          ),
      ],
    );
  }

  Widget _createQuestion(BuildContext context) {
    return _MockCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Question',
            style: TextStyle(
              color: AppColor.foreground(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const TextField(
            enabled: false,
            maxLines: 3,
            decoration: InputDecoration(hintText: 'Write your question...'),
          ),
          const SizedBox(height: 18),
          Text(
            'Answer options',
            style: TextStyle(
              color: AppColor.foreground(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final option in ['Option A', 'Option B', 'Option C', 'Option D'])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                enabled: false,
                decoration: InputDecoration(
                  hintText: option,
                  prefixIcon: const Icon(Icons.radio_button_unchecked),
                ),
              ),
            ),
          const SizedBox(height: 8),
          AppButton.filled(
            onPressed: null,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save question'),
          ),
        ],
      ),
    );
  }

  Widget _analytics(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _metric(context, 'Quizzes', '12')),
            const SizedBox(width: 12),
            Expanded(child: _metric(context, 'Participation', '84%')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _metric(context, 'Average score', '76%')),
            const SizedBox(width: 12),
            Expanded(child: _metric(context, 'Members active', '28')),
          ],
        ),
        const SizedBox(height: 16),
        _MockCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quiz performance',
                style: TextStyle(
                  color: AppColor.foreground(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              for (final bar in [
                ('Quiz 1', 0.72),
                ('Quiz 2', 0.88),
                ('Quiz 3', 0.64),
              ]) ...[
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        bar.$1,
                        style: TextStyle(
                          color: AppColor.textSecondary(context),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: bar.$2,
                          minHeight: 10,
                          color: AppColor.primary(context),
                          backgroundColor: AppColor.primaryLight(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(bar.$2 * 100).round()}%',
                      style: TextStyle(
                        color: AppColor.foreground(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _metric(BuildContext context, String label, String value) {
    return _MockCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColor.primary(context),
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: AppColor.textSecondary(context),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _MockCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _MockCard({required this.child, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: padding,
      decoration: BoxDecoration(
        color: AppColor.cardBackground(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.border(context)),
      ),
      child: child,
    );
  }
}
