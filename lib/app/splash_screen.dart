import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../core/widgets/app_notification.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  // WiFi Pulse Animation
  late AnimationController _pulseController;
  late Animation<Color?> _wifiColorAnimation;

  Timer? _offlineTimer;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();

    // 1. Entrance Animation
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOutBack),
      ),
    );

    _entranceController.forward();

    // 2. WiFi Pulse Animation (Runs endlessly until timeout)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _wifiColorAnimation = ColorTween(
      begin: Colors.red,
      end: Colors.blue,
    ).animate(_pulseController);

    // 3. 7-Second Offline Timeout
    _offlineTimer = Timer(const Duration(seconds: 15), () {
      if (mounted) {
        // Stop pulse, snap to red
        _pulseController.stop();

        setState(() {
          _isOffline = true;
        });

        // Show notification AFTER 15 seconds
        AppNotification.show(
          context,
          message: 'You seem to be offline. Please check your connection.',
          type: AppNotificationType.error,
          duration: const Duration(seconds: 5),
        );
      }
    });
  }

  @override
  void dispose() {
    _offlineTimer?.cancel();
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: SafeArea(
        child: Stack(
          children: [
            // --- WiFi Indicator (Top Right) ---
            Positioned(
              top: 16,
              right: 20,
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      // If offline, force red. Otherwise, use the pulsing color.
                      final color = _isOffline
                          ? Colors.red
                          : _wifiColorAnimation.value;
                      return Icon(Icons.wifi_rounded, color: color, size: 28);
                    },
                  ),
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
              ),
            ),

            // --- Main Content ---
            SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppColor.primary(context),
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColor.primary(context)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 32,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 64,
                            ),
                          ),
                          const SizedBox(height: 24),

                          Text(
                            'Quizzie',
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                              color: AppColor.primary(context),
                              letterSpacing: -1.0,
                            ),
                          ),
                          const SizedBox(height: 8),

                          Text(
                            'Classroom, Quizzes & live assessments',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColor.textSecondary(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      children: [
                        SizedBox(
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
                        const SizedBox(height: 16),
                        Text(
                          'Preparing your workspace...',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColor.textSecondary(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
