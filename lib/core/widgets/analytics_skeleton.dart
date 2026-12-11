import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';

class ClassroomAnalyticsSkeleton extends StatefulWidget {
  const ClassroomAnalyticsSkeleton({super.key});

  @override
  State<ClassroomAnalyticsSkeleton> createState() =>
      ClassroomAnalyticsSkeletonState();
}

class ClassroomAnalyticsSkeletonState extends State<ClassroomAnalyticsSkeleton>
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
    final borderColor = AppColor.border(context);
    final bone = borderColor.withValues(alpha: 0.52);
    final softBone = borderColor.withValues(alpha: 0.34);
    final highlight = AppColor.foreground(context).withValues(alpha: 0.08);

    return AnimatedBuilder(
      animation: _shimmerController,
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
      child: IgnorePointer(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // 1. Top 2x2 Metric Grid
            Row(
              children: [
                Expanded(
                  child: _SkeletonMetricCard(
                    cardBg: cardBg,
                    borderColor: borderColor,
                    bone: bone,
                    softBone: softBone,
                    valueWidth: 44,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SkeletonMetricCard(
                    cardBg: cardBg,
                    borderColor: borderColor,
                    bone: bone,
                    softBone: softBone,
                    valueWidth: 38,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SkeletonMetricCard(
                    cardBg: cardBg,
                    borderColor: borderColor,
                    bone: bone,
                    softBone: softBone,
                    valueWidth: 74,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SkeletonMetricCard(
                    cardBg: cardBg,
                    borderColor: borderColor,
                    bone: bone,
                    softBone: softBone,
                    valueWidth: 32,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // 2. Hardest Questions Header + 1 Compact Skeleton Card
            _SkeletonSectionHeader(
              cardBg: cardBg,
              bone: bone,
              softBone: softBone,
              titleWidth: 146,
              subtitleWidth: 162,
            ),
            const SizedBox(height: 12),
            _SkeletonHardQuestionCard(
              cardBg: cardBg,
              borderColor: borderColor,
              bone: bone,
              softBone: softBone,
            ),

            const SizedBox(height: 20),

            // 3. Student Performance Header + Search/Sort Bar + 1 Student Card
            _SkeletonSectionHeader(
              cardBg: cardBg,
              bone: bone,
              softBone: softBone,
              titleWidth: 164,
              subtitleWidth: 152,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        _AnalyticsBone(
                          width: 18,
                          height: 18,
                          radius: 6,
                          color: softBone,
                        ),
                        const SizedBox(width: 10),
                        _AnalyticsBone(
                          width: 118,
                          height: 13,
                          radius: 5,
                          color: softBone,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      _AnalyticsBone(
                        width: 16,
                        height: 16,
                        radius: 5,
                        color: bone,
                      ),
                      const SizedBox(width: 6),
                      _AnalyticsBone(
                        width: 38,
                        height: 12,
                        radius: 5,
                        color: bone,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _SkeletonStudentCard(
              cardBg: cardBg,
              borderColor: borderColor,
              bone: bone,
              softBone: softBone,
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonMetricCard extends StatelessWidget {
  const _SkeletonMetricCard({
    required this.cardBg,
    required this.borderColor,
    required this.bone,
    required this.softBone,
    required this.valueWidth,
  });

  final Color cardBg;
  final Color borderColor;
  final Color bone;
  final Color softBone;
  final double valueWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _AnalyticsBone(width: 88, height: 10, radius: 4, color: softBone),
              const Spacer(),
              _AnalyticsBone(width: 28, height: 28, radius: 8, color: bone),
            ],
          ),
          const SizedBox(height: 8),
          _AnalyticsBone(width: valueWidth, height: 26, radius: 7, color: bone),
          const SizedBox(height: 4),
          _AnalyticsBone(width: 102, height: 11, radius: 4, color: softBone),
        ],
      ),
    );
  }
}

class _SkeletonSectionHeader extends StatelessWidget {
  const _SkeletonSectionHeader({
    required this.cardBg,
    required this.bone,
    required this.softBone,
    required this.titleWidth,
    required this.subtitleWidth,
  });

  final Color cardBg;
  final Color bone;
  final Color softBone;
  final double titleWidth;
  final double subtitleWidth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          _AnalyticsBone(width: 34, height: 34, radius: 10, color: bone),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AnalyticsBone(
                width: titleWidth,
                height: 17,
                radius: 6,
                color: bone,
              ),
              const SizedBox(height: 4),
              _AnalyticsBone(
                width: subtitleWidth,
                height: 11,
                radius: 4,
                color: softBone,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonHardQuestionCard extends StatelessWidget {
  const _SkeletonHardQuestionCard({
    required this.cardBg,
    required this.borderColor,
    required this.bone,
    required this.softBone,
  });

  final Color cardBg;
  final Color borderColor;
  final Color bone;
  final Color softBone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _AnalyticsBone(width: 32, height: 32, radius: 8, color: bone),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AnalyticsBone(
                      width: double.infinity,
                      height: 13,
                      radius: 5,
                      color: bone,
                    ),
                    const SizedBox(height: 5),
                    _AnalyticsBone(
                      width: 148,
                      height: 13,
                      radius: 5,
                      color: softBone,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _AnalyticsBone(width: 48, height: 22, radius: 20, color: bone),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _AnalyticsBone(
                  width: double.infinity,
                  height: 46,
                  radius: 10,
                  color: softBone,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _AnalyticsBone(
                  width: double.infinity,
                  height: 46,
                  radius: 10,
                  color: softBone,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _AnalyticsBone(
                  width: double.infinity,
                  height: 46,
                  radius: 10,
                  color: softBone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _AnalyticsBone(
            width: double.infinity,
            height: 8,
            radius: 8,
            color: bone,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _AnalyticsBone(
                width: 112,
                height: 11,
                radius: 4,
                color: softBone,
              ),
              const Spacer(),
              _AnalyticsBone(width: 16, height: 16, radius: 5, color: softBone),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonStudentCard extends StatelessWidget {
  const _SkeletonStudentCard({
    required this.cardBg,
    required this.borderColor,
    required this.bone,
    required this.softBone,
  });

  final Color cardBg;
  final Color borderColor;
  final Color bone;
  final Color softBone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _AnalyticsBone(width: 44, height: 44, radius: 22, color: bone),
              const SizedBox(width: 12),
              Expanded(
                child: _AnalyticsBone(
                  width: 128,
                  height: 15,
                  radius: 6,
                  color: bone,
                ),
              ),
              _AnalyticsBone(width: 62, height: 22, radius: 20, color: bone),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _AnalyticsBone(
                  width: double.infinity,
                  height: 38,
                  radius: 8,
                  color: softBone,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _AnalyticsBone(
                  width: double.infinity,
                  height: 38,
                  radius: 8,
                  color: softBone,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _AnalyticsBone(
                  width: double.infinity,
                  height: 38,
                  radius: 8,
                  color: softBone,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnalyticsBone extends StatelessWidget {
  const _AnalyticsBone({
    required this.width,
    required this.height,
    required this.radius,
    required this.color,
  });

  final double width;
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
