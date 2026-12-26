import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class GlassBorder extends StatelessWidget {
  const GlassBorder({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.shape = BoxShape.rectangle,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _GlassEdge(
      borderRadius,
      shape,
      Theme.of(context).brightness == Brightness.dark,
    ),
    child: child,
  );
}

class GlassSheetHandle extends StatelessWidget {
  const GlassSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: GlassBorder(
      borderRadius: BorderRadius.circular(4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const SizedBox(width: 40, height: 6),
      ),
    ),
  );
}

class GlassMenuBorder extends RoundedRectangleBorder {
  const GlassMenuBorder({this.dark = false})
    : super(borderRadius: const BorderRadius.all(Radius.circular(18)));

  final bool dark;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.save();
    canvas.translate(rect.left, rect.top);
    _GlassEdge(
      BorderRadius.circular(18),
      BoxShape.rectangle,
      dark,
    ).paint(canvas, rect.size);
    canvas.restore();
  }
}

class _GlassEdge extends CustomPainter {
  const _GlassEdge(this.radius, this.shape, this.dark);

  final BorderRadius radius;
  final BoxShape shape;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side < 5) return;
    final rect = Offset.zero & size;
    final circle = Rect.fromCircle(center: rect.center, radius: side / 2);
    final edge =
        (shape == BoxShape.circle
                ? RRect.fromRectAndRadius(circle, Radius.circular(side / 2))
                : radius.toRRect(rect))
            .deflate(0.6);
    final corner = side * (1 - 1 / math.sqrt2) / 2;
    final points = shape == BoxShape.circle
        ? [
            circle.topLeft + Offset(corner, corner),
            circle.bottomRight - Offset(corner, corner),
          ]
        : [
            rect.topLeft +
                Offset(radius.topLeft.x * 0.3, radius.topLeft.y * 0.3),
            rect.bottomRight -
                Offset(radius.bottomRight.x * 0.3, radius.bottomRight.y * 0.3),
          ];
    final spread = math.min(side * 0.32, 42.0);
    final strength = dark ? 0.42 : 0.66;
    canvas.save();
    canvas.clipRRect(edge);
    for (var i = 0; i < points.length; i++) {
      final alpha = strength * (i == 0 ? 1 : 0.8);
      final shader = ui.Gradient.radial(
        points[i],
        spread,
        [
          Colors.white.withValues(alpha: alpha),
          Colors.white.withValues(alpha: alpha * 0.4),
          Colors.white.withValues(alpha: 0),
        ],
        [0, 0.45, 1],
      );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
        ..shader = shader;
      canvas.drawRRect(edge, paint);
      paint
        ..strokeWidth = 1.2
        ..maskFilter = null;
      canvas.drawRRect(edge, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassEdge oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.shape != shape ||
      oldDelegate.dark != dark;
}
