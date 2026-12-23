import 'package:material_ui/material_ui.dart';

class GlassBorder extends StatelessWidget {
  const GlassBorder({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  });

  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(foregroundPainter: _GlassEdge(borderRadius), child: child);
}

class _GlassEdge extends CustomPainter {
  const _GlassEdge(this.radius);

  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 5 || size.height < 5) return;
    final rect = Offset.zero & size;
    final edge = radius.toRRect(rect).deflate(0.75);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xBFFFFFFF),
          Color(0x30FFFFFF),
          Color(0x18FFFFFF),
          Color(0x70FFFFFF),
        ],
        stops: [0, 0.35, 0.72, 1],
      ).createShader(rect);
    canvas.drawRRect(edge, paint);
    paint
      ..strokeWidth = 0.5
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x30FFFFFF), Color(0x00FFFFFF), Color(0x25FFFFFF)],
      ).createShader(rect);
    canvas.drawRRect(radius.toRRect(rect).deflate(2.25), paint);
  }

  @override
  bool shouldRepaint(_GlassEdge oldDelegate) => oldDelegate.radius != radius;
}
