import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../core/widgets/app_notification.dart';
import '../core/widgets/quizzie_logo.dart';
import '../features/auth/auth_notifier.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  // Tune these on a real device.
  static const _nativeSplashBuffer = Duration(milliseconds: 300);
  static const _holdAfterEntrance = Duration(milliseconds: 600);

  late AnimationController _controller;

  // Entrance animations
  late Animation<double> _iconScale;
  late Animation<double> _quizzieProgress;
  late Animation<double> _loaderProgress;
  late Animation<double> _wifiOpacity;

  // WiFi Pulse Animation
  late AnimationController _pulseController;
  late Animation<Color?> _wifiColorAnimation;

  Timer? _offlineTimer;
  bool _isOffline = false;
  bool _entranceComplete = false;
  bool _navigationStarted = false;

  // Route transition handling
  Animation<double>? _routeAnimation;
  AnimationStatusListener? _routeStatusListener;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      animationBehavior: AnimationBehavior.preserve,
    );

    // Icon expands first.
    _iconScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 400 / 1100, curve: Curves.easeOutBack),
      ),
    );

    // Quizzie text slides down and expands.
    _quizzieProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(200 / 1100, 500 / 1100, curve: Curves.easeOutCubic),
    );

    // Loading bar slides down into place.
    _loaderProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(300 / 1100, 500 / 1100, curve: Curves.easeOutCubic),
    );

    // WiFi fade-in.
    _wifiOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 400 / 1100, curve: Curves.easeOut),
      ),
    );

    // WiFi Pulse Animation (Runs endlessly until timeout)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _wifiColorAnimation = ColorTween(
      begin: Colors.red,
      end: Colors.blue,
    ).animate(_pulseController);

    // 15-Second Offline Timeout
    _offlineTimer = Timer(const Duration(seconds: 15), _showOffline);

    // Delay the entrance until the screen is actually visible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startWhenVisible();
    });
  }

  void _showOffline() {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;

    _pulseController.stop();
    setState(() {
      _isOffline = true;
    });

    AppNotification.show(
      context,
      message: 'You seem to be offline. Please check your connection.',
      type: AppNotificationType.error,
      duration: const Duration(seconds: 5),
    );
  }

  /// Waits for the first frame to be rasterized and the native splash to clear.
  Future<void> _startWhenVisible() async {
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    await Future<void>.delayed(_nativeSplashBuffer);
    _scheduleEntranceStart();
  }

  /// Waits for any route transition to finish, then starts.
  void _scheduleEntranceStart() {
    if (!mounted) return;

    final routeAnimation = ModalRoute.of(context)?.animation;

    if (routeAnimation != null &&
        routeAnimation.status != AnimationStatus.completed) {
      // The route is still animating in, so wait for it to finish.
      _routeAnimation = routeAnimation;
      _routeStatusListener = (status) {
        if (status == AnimationStatus.completed) {
          routeAnimation.removeStatusListener(_routeStatusListener!);
          _routeAnimation = null;
          _routeStatusListener = null;
          _startEntranceAnimation();
        }
      };
      routeAnimation.addStatusListener(_routeStatusListener!);
    } else {
      // Initial route (or already completed): start right away.
      _startEntranceAnimation();
    }
  }

  Future<void> _startEntranceAnimation() async {
    if (!mounted) return;

    await _controller.forward();
    // Keep the finished screen visible before moving on.
    await Future<void>.delayed(_holdAfterEntrance);

    if (!mounted) return;
    _entranceComplete = true;
    _navigateAfterEntrance();
  }

  void _navigateAfterEntrance() {
    if (!_entranceComplete || _navigationStarted) return;

    final auth = ref.read(authProvider);
    if (auth.isLoading && !auth.hasValue) return;

    _navigationStarted = true;
    _offlineTimer?.cancel();
    context.push(auth.value == null ? '/auth' : '/home');
  }

  @override
  void dispose() {
    _offlineTimer?.cancel();
    if (_routeAnimation != null && _routeStatusListener != null) {
      _routeAnimation!.removeStatusListener(_routeStatusListener!);
    }
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, _) => _navigateAfterEntrance());

    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: SafeArea(
        child: Stack(
          children: [
            // --- WiFi Indicator (Top Right) ---
            Positioned(
              top: 16,
              right: 20,
              child: FadeTransition(
                opacity: _wifiOpacity,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    final color = _isOffline
                        ? Colors.red
                        : _wifiColorAnimation.value;
                    return Column(
                      children: [
                        Icon(Icons.wifi_rounded, color: color, size: 28),
                        const SizedBox(height: 4),
                        Text(
                          _isOffline ? 'Disconnected' : 'Connecting...',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _isOffline ? Colors.red : Colors.blue,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),

            // --- Main Content ---
            Positioned.fill(
              child: CustomMultiChildLayout(
                delegate: _SplashLayout(
                  _controller,
                  _quizzieProgress,
                  _loaderProgress,
                ),
                children: [
                  LayoutId(
                    id: 'logo',
                    child: ScaleTransition(
                      scale: _iconScale,
                      child: Hero(
                        tag: 'quizzie-logo',
                        child: const QuizzieLogo(size: 112),
                      ),
                    ),
                  ),
                  LayoutId(
                    id: 'text',
                    child: ScaleTransition(
                      scale: _quizzieProgress,
                      child: Text(
                        'Quizzie',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: AppColor.primary(context),
                          letterSpacing: -1.0,
                        ),
                      ),
                    ),
                  ),
                  LayoutId(
                    id: 'bar',
                    child: ScaleTransition(
                      scale: _loaderProgress,
                      child: SizedBox(
                        width: 60,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            minHeight: 4,
                            backgroundColor: AppColor.primaryLight(context),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColor.primary(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashLayout extends MultiChildLayoutDelegate {
  _SplashLayout(this.controller, this.text, this.bar)
    : super(relayout: controller);

  final Animation<double> controller;
  final Animation<double> text;
  final Animation<double> bar;

  @override
  void performLayout(Size size) {
    final constraints = BoxConstraints.loose(size);
    final logoSize = layoutChild('logo', constraints);
    final textSize = layoutChild('text', constraints);
    final barSize = layoutChild('bar', constraints);
    final top =
        ((size.height -
                    logoSize.height -
                    24 -
                    textSize.height -
                    barSize.height -
                    48) /
                2)
            .clamp(0.0, size.height);
    final logoCenter = Offset(size.width / 2, top + logoSize.height / 2);
    final textCenter = Offset(
      size.width / 2,
      top + logoSize.height + 24 + textSize.height / 2,
    );
    final barCenter = Offset(
      size.width / 2,
      size.height - 48 - barSize.height / 2,
    );
    positionChild('logo', logoCenter - logoSize.center(Offset.zero));
    positionChild(
      'text',
      Offset.lerp(logoCenter, textCenter, text.value)! -
          textSize.center(Offset.zero),
    );
    positionChild(
      'bar',
      Offset.lerp(textCenter, barCenter, bar.value)! -
          barSize.center(Offset.zero),
    );
  }

  @override
  bool shouldRelayout(_SplashLayout oldDelegate) =>
      controller != oldDelegate.controller ||
      text != oldDelegate.text ||
      bar != oldDelegate.bar;
}
