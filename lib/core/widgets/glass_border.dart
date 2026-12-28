import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'quizzie_bg.dart';

class GlassBorder extends StatelessWidget {
  const GlassBorder({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.shape = BoxShape.rectangle,
    this.color,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final BoxShape shape;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: QuizzieGlassPainter(
      radius: borderRadius,
      shape: shape,
      colors: [
        color ?? AppColor.glassSurface(context),
        color ?? AppColor.glassSurface(context),
      ],
      dark: Theme.of(context).brightness == Brightness.dark,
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
    QuizzieGlassPainter(
      radius: BorderRadius.circular(18),
      shape: BoxShape.rectangle,
      colors: [
        if (dark) Colors.black else Colors.white,
        if (dark) Colors.black else Colors.white,
      ],
      dark: dark,
    ).paint(canvas, rect.size);
    canvas.restore();
  }
}
