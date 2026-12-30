import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';

class QuizListSkeleton extends StatefulWidget {
  const QuizListSkeleton({super.key, this.showCreateButton = true});

  final bool showCreateButton;

  @override
  State<QuizListSkeleton> createState() => QuizListSkeletonState();
}

class QuizListSkeletonState extends State<QuizListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColor.cardBackground(context);
    final bone = AppColor.border(context).withValues(alpha: 0.45);
    final softBone = AppColor.border(context).withValues(alpha: 0.28);
    final highlight = AppColor.foreground(context).withValues(alpha: 0.08);

    final staticBody = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showCreateButton) ...[
            _QuizSkeletonBone(height: 46, radius: 14, color: bone),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              _QuizSkeletonBone(width: 96, height: 18, radius: 6, color: bone),
              const SizedBox(width: 8),
              _QuizSkeletonBone(
                width: 28,
                height: 22,
                radius: 20,
                color: softBone,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ClipRect(
              child: Wrap(
                runSpacing: 12,
                clipBehavior: Clip.hardEdge,
                children: [
                  _QuizSkeletonCard(
                    cardBg: cardBg,
                    bone: bone,
                    softBone: softBone,
                    showActionBar: true,
                    chipCount: 2,
                  ),
                  _QuizSkeletonCard(
                    cardBg: cardBg,
                    bone: bone,
                    softBone: softBone,
                    showActionBar: false,
                    chipCount: 2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return AnimatedBuilder(
      animation: _shimmerController,
      child: staticBody,
      builder: (context, child) {
        final slide = (_shimmerController.value * 2.4) - 1.2;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-1.0 + slide, -0.2),
            end: Alignment(1.0 + slide, 0.2),
            colors: [Colors.transparent, highlight, Colors.transparent],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

class _QuizSkeletonCard extends StatelessWidget {
  const _QuizSkeletonCard({
    required this.cardBg,
    required this.bone,
    required this.softBone,
    required this.showActionBar,
    required this.chipCount,
  });

  final Color cardBg;
  final Color bone;
  final Color softBone;
  final bool showActionBar;
  final int chipCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _QuizSkeletonBone(width: 44, height: 44, radius: 13, color: bone),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _QuizSkeletonBone(
                      width: 185,
                      height: 16,
                      radius: 6,
                      color: bone,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (var i = 0; i < chipCount; i++)
                          _QuizSkeletonBone(
                            width: i == 0 ? 58 : 66,
                            height: 20,
                            radius: 20,
                            color: softBone,
                          ),
                        _QuizSkeletonBone(
                          width: 118,
                          height: 12,
                          radius: 5,
                          color: softBone,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _QuizSkeletonBone(
                width: 20,
                height: 24,
                radius: 6,
                color: softBone,
              ),
            ],
          ),
          if (showActionBar) ...[
            const SizedBox(height: 14),
            _QuizSkeletonBone(height: 42, radius: 14, color: softBone),
          ],
        ],
      ),
    );
  }
}

class _QuizSkeletonBone extends StatelessWidget {
  const _QuizSkeletonBone({
    this.width,
    required this.height,
    required this.radius,
    required this.color,
  });

  final double? width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
