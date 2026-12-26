import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'glass_border.dart';
import 'quizzie_bg.dart';

enum AppNotificationType { success, error, info }

class AppNotification {
  static OverlayEntry? _activeEntry;

  static void show(
    BuildContext context, {
    required String message,
    AppNotificationType type = AppNotificationType.info,
    Duration duration = const Duration(seconds: 4),
  }) {
    showOnOverlay(
      Overlay.of(context, rootOverlay: true),
      message: message,
      type: type,
      duration: duration,
    );
  }

  static void showOnOverlay(
    OverlayState overlay, {
    required String message,
    AppNotificationType type = AppNotificationType.info,
    Duration duration = const Duration(seconds: 4),
  }) {
    _activeEntry?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + 12,
        left: 16,
        right: 16,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppNotificationBanner(
              message: message,
              type: type,
              duration: duration,
              onDismiss: () {
                if (identical(_activeEntry, entry)) {
                  _activeEntry = null;
                  entry.remove();
                }
              },
            ),
          ),
        ),
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class AppNotificationBanner extends StatefulWidget {
  const AppNotificationBanner({
    super.key,
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismiss,
  });

  final String message;
  final AppNotificationType type;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  State<AppNotificationBanner> createState() => _AppNotificationBannerState();
}

class _AppNotificationBannerState extends State<AppNotificationBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _controller.forward().then((_) {
      if (mounted && !_dismissing) {
        _timer = Timer(Duration(seconds: 400), _dismiss);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _timer?.cancel();
    await _controller.reverse();
    if (mounted) widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (widget.type) {
      AppNotificationType.success => (
        const Color(0xFF10B981),
        Icons.check_circle_rounded,
      ),
      AppNotificationType.error => (
        const Color(0xFFEF4444),
        Icons.error_rounded,
      ),
      AppNotificationType.info => (
        AppColor.primary(context),
        Icons.info_rounded,
      ),
    };
    const textStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      fontSize: 14,
      height: 1.4,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final text = TextPainter(
          text: TextSpan(text: widget.message, style: textStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 5,
          ellipsis: '…',
        )..layout(maxWidth: math.max(1, width - 104));
        final height = math.max(48.0, text.height + 16);
        text.dispose();
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final slide = const Interval(
              0,
              1 / 3,
              curve: Curves.easeOutCubic,
            ).transform(_controller.value);
            final expand = const Interval(
              1 / 3,
              1,
              curve: Curves.easeInOutCubic,
            ).transform(_controller.value);
            return Transform.translate(
              offset: Offset(0, -(height + 48) * (1 - slide)),
              child: SizedBox(
                width: ui.lerpDouble(48, width, expand),
                height: ui.lerpDouble(48, height, expand),
                child: QuizzieBg(
                  color: color,
                  variant: true,
                  borderRadius: BorderRadius.circular(24),
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: width,
                    maxWidth: width,
                    minHeight: height,
                    maxHeight: height,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: GlassBorder(
                              shape: BoxShape.circle,
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  icon,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Opacity(
                            opacity: expand,
                            child: Text(
                              widget.message,
                              style: textStyle,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Opacity(
                          opacity: expand,
                          child: IgnorePointer(
                            ignoring: expand < 0.8,
                            child: GlassBorder(
                              shape: BoxShape.circle,
                              child: SizedBox.square(
                                dimension: 36,
                                child: IconButton(
                                  tooltip: 'Dismiss notification',
                                  padding: EdgeInsets.zero,
                                  onPressed: _dismiss,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
