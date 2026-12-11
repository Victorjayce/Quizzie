import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';

class ClassroomDetailSkeleton extends StatefulWidget {
  const ClassroomDetailSkeleton({super.key, this.includeHeader = false});

  final bool includeHeader;

  @override
  State<ClassroomDetailSkeleton> createState() =>
      ClassroomDetailSkeletonState();
}

class ClassroomDetailSkeletonState extends State<ClassroomDetailSkeleton>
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
    final baseColor = AppColor.cardBackground(context);
    final boneColor = AppColor.border(context).withValues(alpha: 0.45);
    final softBoneColor = AppColor.border(context).withValues(alpha: 0.3);
    final highlightColor = AppColor.foreground(context).withValues(alpha: 0.08);

    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        final slide = (_shimmerController.value * 2.4) - 1.2;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-1.0 + slide, -0.2),
            end: Alignment(1.0 + slide, 0.2),
            colors: [Colors.transparent, highlightColor, Colors.transparent],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(bounds),
          child: child,
        );
      },
      child: Stack(
        children: [
          ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              if (widget.includeHeader) ...[
                // --- Matches SliverAppBar (expandedHeight: 240) ---
                Container(
                  height: 240,
                  color: boneColor,
                  padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top back & settings circular buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _DetailSkeletonBox(
                            width: 40,
                            height: 40,
                            radius: 20,
                            color: baseColor.withValues(alpha: 0.65),
                          ),
                          _DetailSkeletonBox(
                            width: 40,
                            height: 40,
                            radius: 20,
                            color: baseColor.withValues(alpha: 0.65),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Join code badge + classroom title
                      _DetailSkeletonBox(
                        width: 76,
                        height: 22,
                        radius: 6,
                        color: baseColor.withValues(alpha: 0.8),
                      ),
                      const SizedBox(height: 8),
                      _DetailSkeletonBox(
                        width: 220,
                        height: 26,
                        radius: 8,
                        color: baseColor.withValues(alpha: 0.75),
                      ),
                    ],
                  ),
                ),

                // --- Matches Tutor & Member Count Card ---
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: baseColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _DetailSkeletonBox(
                            width: 32,
                            height: 32,
                            radius: 16,
                            color: boneColor,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _DetailSkeletonBox(
                                width: 32,
                                height: 10,
                                radius: 4,
                                color: softBoneColor,
                              ),
                              const SizedBox(height: 4),
                              _DetailSkeletonBox(
                                width: 108,
                                height: 14,
                                radius: 6,
                                color: boneColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _DetailSkeletonBox(
                            width: 18,
                            height: 18,
                            radius: 9,
                            color: softBoneColor,
                          ),
                          const SizedBox(width: 6),
                          _DetailSkeletonBox(
                            width: 78,
                            height: 14,
                            radius: 6,
                            color: boneColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              // --- Scrollable announcement skeleton cards ---
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 24, 12, 24),
                child: Column(
                  children: [
                    _SkeletonAnnouncementCard(
                      baseColor: baseColor,
                      boneColor: boneColor,
                      softBoneColor: softBoneColor,
                      bodyLines: 3,
                    ),
                    const SizedBox(height: 16),
                    _SkeletonAnnouncementCard(
                      baseColor: baseColor,
                      boneColor: boneColor,
                      softBoneColor: softBoneColor,
                      bodyLines: 2,
                    ),
                  ],
                ),
              ),
            ],
          ),

          // --- Matches Bottom-Left Floating Pill Nav ---
          if (widget.includeHeader)
            Positioned(
              left: 24,
              bottom: 24,
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: baseColor,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: AppColor.border(context)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Active 'Posts' pill
                    _DetailSkeletonBox(
                      width: 84,
                      height: 42,
                      radius: 24,
                      color: boneColor,
                    ),
                    const SizedBox(width: 12),
                    _DetailSkeletonBox(
                      width: 22,
                      height: 22,
                      radius: 11,
                      color: softBoneColor,
                    ),
                    const SizedBox(width: 20),
                    _DetailSkeletonBox(
                      width: 22,
                      height: 22,
                      radius: 11,
                      color: softBoneColor,
                    ),
                    const SizedBox(width: 20),
                    _DetailSkeletonBox(
                      width: 22,
                      height: 22,
                      radius: 11,
                      color: softBoneColor,
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SkeletonAnnouncementCard extends StatelessWidget {
  const _SkeletonAnnouncementCard({
    required this.baseColor,
    required this.boneColor,
    required this.softBoneColor,
    this.bodyLines = 3,
  });

  final Color baseColor;
  final Color boneColor;
  final Color softBoneColor;
  final int bodyLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author header row (Avatar + Name/Role pill + Timestamp)
          Row(
            children: [
              _DetailSkeletonBox(
                width: 38,
                height: 38,
                radius: 19,
                color: boneColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _DetailSkeletonBox(
                          width: 112,
                          height: 14,
                          radius: 6,
                          color: boneColor,
                        ),
                        const SizedBox(width: 8),
                        _DetailSkeletonBox(
                          width: 48,
                          height: 16,
                          radius: 10,
                          color: softBoneColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    _DetailSkeletonBox(
                      width: 72,
                      height: 10,
                      radius: 4,
                      color: softBoneColor,
                    ),
                  ],
                ),
              ),
              _DetailSkeletonBox(
                width: 20,
                height: 20,
                radius: 10,
                color: softBoneColor,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Announcement body text lines
          _DetailSkeletonBox(
            width: double.infinity,
            height: 13,
            radius: 6,
            color: boneColor,
          ),
          const SizedBox(height: 8),
          _DetailSkeletonBox(
            width: bodyLines > 2 ? double.infinity : 210,
            height: 13,
            radius: 6,
            color: boneColor,
          ),
          if (bodyLines > 2) ...[
            const SizedBox(height: 8),
            _DetailSkeletonBox(
              width: 185,
              height: 13,
              radius: 6,
              color: softBoneColor,
            ),
          ],

          const SizedBox(height: 16),

          // Reaction pills footer
          Row(
            children: [
              _DetailSkeletonBox(
                width: 48,
                height: 26,
                radius: 14,
                color: softBoneColor,
              ),
              const SizedBox(width: 8),
              _DetailSkeletonBox(
                width: 48,
                height: 26,
                radius: 14,
                color: softBoneColor,
              ),
              const SizedBox(width: 8),
              _DetailSkeletonBox(
                width: 30,
                height: 26,
                radius: 14,
                color: softBoneColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailSkeletonBox extends StatelessWidget {
  const _DetailSkeletonBox({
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
