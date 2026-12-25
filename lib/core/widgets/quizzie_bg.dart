import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'glass_border.dart';

enum QuizzieBgVariation { vivid, soft, subtle }

class QuizzieBg extends StatefulWidget {
  const QuizzieBg({
    super.key,
    required this.child,
    this.variation = QuizzieBgVariation.vivid,
    this.color,
    this.edgeColor,
    this.opacity = 1,
    this.variant = false,
    this.doodle = true,
    this.shape = BoxShape.rectangle,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final QuizzieBgVariation variation;
  final Color? color;
  final Color? edgeColor;
  final double opacity;
  final bool variant;
  final bool doodle;
  final BoxShape shape;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  State<QuizzieBg> createState() => _QuizzieBgState();
}

class _QuizzieBgState extends State<QuizzieBg> {
  late final int _pattern = math.Random().nextInt(5) + 1;

  @override
  Widget build(BuildContext context) {
    final brand = widget.color ?? AppColor.primary(context);
    final surface = AppColor.cardBackground(context);
    final colors = switch (widget.variation) {
      QuizzieBgVariation.vivid => [
        brand,
        Color.lerp(brand, Colors.black, 0.35)!,
      ],
      QuizzieBgVariation.soft => [
        Color.lerp(surface, brand, 0.24)!,
        Color.lerp(surface, brand, 0.09)!,
      ],
      QuizzieBgVariation.subtle => [
        Color.lerp(surface, brand, 0.12)!,
        Color.lerp(surface, brand, 0.03)!,
      ],
    };
    final radius = widget.shape == BoxShape.circle
        ? BorderRadius.circular(10000)
        : widget.borderRadius;
    return GlassBorder(
      shape: widget.shape,
      borderRadius: radius,
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors
                  .map(
                    (c) => c.withValues(
                      alpha: c.a * widget.opacity.clamp(0.0, 1.0),
                    ),
                  )
                  .toList(),
            ),
          ),
          child: CustomPaint(
            foregroundPainter: _EdgeTint(
              radius,
              widget.edgeColor ?? Color.lerp(brand, surface, 0.55)!,
            ),
            painter: widget.doodle
                ? _Doodle(
                    AppColor.foreground(context),
                    widget.variant ? _pattern : 0,
                  )
                : null,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

class _EdgeTint extends CustomPainter {
  const _EdgeTint(this.radius, this.color);

  final BorderRadius radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side < 5) return;
    final edge = radius.toRRect(Offset.zero & size);
    final spread = math.min(4.0, side * 0.08);
    canvas.drawRRect(
      edge.deflate(spread / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = spread
        ..color = color.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, spread * 0.4),
    );
  }

  @override
  bool shouldRepaint(_EdgeTint old) =>
      old.radius != radius || old.color != color;
}

class _Doodle extends CustomPainter {
  const _Doodle(this.color, this.pattern);

  final Color color;
  final int pattern;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0) return;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    if (pattern == 0) {
      final center = Offset(size.width * 0.88, size.height * 0.08);
      canvas.drawCircle(center, side * 0.85, paint);
      canvas.drawCircle(center, side * 0.85 * 0.73, paint);
      return;
    }
    canvas.save();
    canvas.translate(size.width - side, 0);
    canvas.scale(side);
    paint.strokeWidth = 0.012;
    switch (pattern) {
      case 1:
        for (var i = 0; i < 4; i++) {
          canvas.drawCircle(const Offset(0.85, 0.85), 0.18 + i * 0.17, paint);
        }
      case 2:
        for (var i = 0; i < 6; i++) {
          final x = i * 0.18;
          canvas.drawLine(Offset(x, 1), Offset(x + 0.8, 0), paint);
        }
      case 3:
        for (var i = 1; i <= 4; i++) {
          canvas.drawPath(
            _polygon(const Offset(0.85, 0.25), i * 0.18, 6),
            paint,
          );
        }
      case 4:
        canvas.translate(0.9, 0.2);
        canvas.rotate(math.pi / 4);
        for (var i = 1; i <= 4; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: i * 0.22,
                height: i * 0.22,
              ),
              const Radius.circular(0.06),
            ),
            paint,
          );
        }
      case 5:
        for (var i = 1; i <= 3; i++) {
          canvas.drawPath(
            _polygon(const Offset(0.83, 0.24), i * 0.23, 5, star: true),
            paint,
          );
        }
    }
    canvas.restore();
  }

  Path _polygon(Offset center, double radius, int points, {bool star = false}) {
    final path = Path();
    final count = star ? points * 2 : points;
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / count;
      final r = star && i.isOdd ? radius * 0.45 : radius;
      final point = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_Doodle oldDelegate) =>
      oldDelegate.color != color || oldDelegate.pattern != pattern;
}
