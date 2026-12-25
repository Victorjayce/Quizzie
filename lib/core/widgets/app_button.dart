import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'glass_border.dart';
import 'quizzie_bg.dart';

enum _ButtonKind { filled, outlined, text }

class AppButton extends StatelessWidget {
  const AppButton.filled({
    super.key,
    required this.onPressed,
    this.style,
    this.child,
    this.icon,
    this.label,
  }) : _kind = _ButtonKind.filled;
  const AppButton.outlined({
    super.key,
    required this.onPressed,
    this.style,
    this.child,
    this.icon,
    this.label,
  }) : _kind = _ButtonKind.outlined;
  const AppButton.text({
    super.key,
    required this.onPressed,
    this.style,
    this.child,
    this.icon,
    this.label,
  }) : _kind = _ButtonKind.text;

  final VoidCallback? onPressed;
  final ButtonStyle? style;
  final Widget? child, icon, label;
  final _ButtonKind _kind;

  @override
  Widget build(BuildContext context) {
    assert(child != null || (icon != null && label != null));
    final content =
        child ??
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [icon!, const SizedBox(width: 8), label!],
        );
    final color =
        style?.backgroundColor?.resolve({}) ?? AppColor.primary(context);
    final buttonStyle = (style ?? const ButtonStyle()).copyWith(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      side: const WidgetStatePropertyAll(BorderSide.none),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
    final button = switch (_kind) {
      _ButtonKind.filled => FilledButton(
        onPressed: onPressed,
        style: buttonStyle.copyWith(
          foregroundColor:
              style?.foregroundColor ??
              const WidgetStatePropertyAll(Colors.white),
        ),
        child: content,
      ),
      _ButtonKind.outlined => OutlinedButton(
        onPressed: onPressed,
        style: buttonStyle,
        child: content,
      ),
      _ButtonKind.text => TextButton(
        onPressed: onPressed,
        style: buttonStyle,
        child: content,
      ),
    };
    final radius = BorderRadius.circular(20);
    return _kind == _ButtonKind.filled
        ? Opacity(
            opacity: onPressed == null ? 0.55 : 1,
            child: QuizzieBg(
              color: color,
              variant: true,
              borderRadius: radius,
              child: button,
            ),
          )
        : GlassBorder(borderRadius: radius, child: button);
  }
}
