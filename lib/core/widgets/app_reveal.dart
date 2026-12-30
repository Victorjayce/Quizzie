import 'package:material_ui/material_ui.dart';

class AppReveal extends StatelessWidget {
  const AppReveal({
    super.key,
    required this.child,
    this.start = 0,
    this.delay = Duration.zero,
  });

  static const _duration = Duration(milliseconds: 520);
  final Widget child;
  final double start;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final totalDuration = delay + _duration;
    final intervalStart =
        (delay.inMicroseconds +
            (start * _duration.inMicroseconds).round()) /
        totalDuration.inMicroseconds;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: totalDuration,
      curve: Interval(intervalStart, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}
