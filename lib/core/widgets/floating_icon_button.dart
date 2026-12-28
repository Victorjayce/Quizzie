import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'quizzie_bg.dart';

class FloatingIconButton extends StatelessWidget {
  const FloatingIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 48,
    this.color,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final Color? color;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    heightFactor: 1,
    child: SizedBox.square(
      dimension: size,
      child: QuizzieBg(
        shape: BoxShape.circle,
        mode: QuizzieBgMode.glint,
        color: color ?? AppColor.glassSurface(context),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          icon: Icon(
            icon,
            size: size * 0.45,
            color: iconColor ?? AppColor.foreground(context),
          ),
        ),
      ),
    ),
  );
}

class GlassFab extends StatelessWidget {
  const GlassFab({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) => QuizzieBg(
    shape: BoxShape.circle,
    color: backgroundColor,
    mode: QuizzieBgMode.glint,
    child: SizedBox.square(
      dimension: 48,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: foregroundColor == Colors.white
              ? backgroundColor
              : foregroundColor,
        ),
      ),
    ),
  );
}
