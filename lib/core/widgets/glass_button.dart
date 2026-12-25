import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'quizzie_bg.dart';

class GlassButton extends StatelessWidget {
  factory GlassButton.icon({
    Key? key,
    required VoidCallback? onPressed,
    required Widget icon,
    required Widget label,
    QuizzieBgVariation variation = QuizzieBgVariation.vivid,
  }) => GlassButton(
    key: key,
    onPressed: onPressed,
    variation: variation,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [icon, const SizedBox(width: 8), label],
    ),
  );

  const GlassButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color,
    this.foregroundColor,
    this.variation = QuizzieBgVariation.vivid,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
  });

  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? foregroundColor;
  final QuizzieBgVariation variation;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.55 : 1,
    child: QuizzieBg(
      color: color ?? AppColor.primary(context),
      variation: variation,
      variant: true,
      borderRadius: BorderRadius.circular(20),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor:
              foregroundColor ??
              (variation == QuizzieBgVariation.vivid
                  ? Colors.white
                  : AppColor.foreground(context)),
          padding: padding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: child,
      ),
    ),
  );
}
