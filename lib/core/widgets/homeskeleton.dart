import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';

class HomeScreenSkeleton extends StatefulWidget {
  const HomeScreenSkeleton({super.key});

  @override
  State<HomeScreenSkeleton> createState() => HomeScreenSkeletonState();
}

class HomeScreenSkeletonState extends State<HomeScreenSkeleton>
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
      child: Padding(
        padding: const EdgeInsets.fromLTRB(17, 4, 17, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SkeletonClassroomCard(baseColor: baseColor, boneColor: boneColor),
            const SizedBox(height: 16),
            _SkeletonClassroomCard(baseColor: baseColor, boneColor: boneColor),
          ],
        ),
      ),
    );
  }
}

class _SkeletonClassroomCard extends StatelessWidget {
  const _SkeletonClassroomCard({
    required this.baseColor,
    required this.boneColor,
  });

  final Color baseColor;
  final Color boneColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Matches _ClassroomCard 16 / 7 banner
          AspectRatio(
            aspectRatio: 16 / 7,
            child: Container(
              decoration: BoxDecoration(
                color: boneColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Stack(
                children: [
                  // Top-right status pill placeholder
                  Align(
                    alignment: Alignment.topRight,
                    child: _SkeletonBox(
                      width: 92,
                      height: 22,
                      radius: 20,
                      color: baseColor.withValues(alpha: 0.8),
                    ),
                  ),
                  // Bottom-left classroom title & bottom-right action circle
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 2),
                      child: _SkeletonBox(
                        width: 170,
                        height: 22,
                        radius: 8,
                        color: baseColor.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: _SkeletonBox(
                      width: 36,
                      height: 36,
                      radius: 18,
                      color: baseColor.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Matches _ClassroomCard member count footer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _SkeletonBox(
                  width: 20,
                  height: 20,
                  radius: 10,
                  color: boneColor,
                ),
                const SizedBox(width: 8),
                _SkeletonBox(
                  width: 96,
                  height: 14,
                  radius: 6,
                  color: boneColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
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
