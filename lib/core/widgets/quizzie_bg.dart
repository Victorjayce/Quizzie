import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';

enum QuizzieBgVariation { vivid, soft, subtle }

class QuizzieBg extends StatelessWidget {
  const QuizzieBg({
    super.key,
    required this.child,
    this.variation = QuizzieBgVariation.vivid,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final QuizzieBgVariation variation;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final brand = AppColor.primary(context);
    final surface = AppColor.cardBackground(context);
    final colors = switch (variation) {
      QuizzieBgVariation.vivid => [brand, const Color(0xFF25217E)],
      QuizzieBgVariation.soft => [
        Color.lerp(surface, brand, 0.24)!,
        Color.lerp(surface, brand, 0.09)!,
      ],
      QuizzieBgVariation.subtle => [
        Color.lerp(surface, brand, 0.12)!,
        Color.lerp(surface, brand, 0.03)!,
      ],
    };
    return ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: CustomPaint(
          painter: _Rings(AppColor.foreground(context)),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _Rings extends CustomPainter {
  const _Rings(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) * 0.85;
    final center = Offset(size.width * 0.88, size.height * 0.08);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(center, radius * 0.73, paint);
  }

  @override
  bool shouldRepaint(_Rings oldDelegate) => oldDelegate.color != color;
}
