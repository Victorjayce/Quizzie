import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/app_colors.dart';
import '../core/network/api_exception.dart';
import '../core/widgets/app_notification.dart';
import '../data/models/user_profile.dart';
import '../features/auth/auth_notifier.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  // Toggle State
  bool _isLogin = true;
  bool _togglePositionIsLogin = true;
  bool _showFormContent = true;

  // Controllers
  final _loginEmail = TextEditingController();
  final _loginPassword = TextEditingController();
  final _signupUserName = TextEditingController();
  final _signupEmail = TextEditingController();
  final _signupPassword = TextEditingController();
  final _loginFormKey = GlobalKey<FormState>();
  final _signupFormKey = GlobalKey<FormState>();

  // UI State
  bool _showLoginPassword = false;
  bool _showSignupPassword = false;
  String _role = 'Student';

  // Animation Controllers
  late AnimationController _entranceController;
  late Animation<Offset> _entranceSlide;
  late Animation<double> _entranceFade;

  // Perfectly tuned durations
  final Duration _resizeDuration = const Duration(milliseconds: 400);
  final Duration _toggleSlideDuration = const Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    _setupEntranceAnimation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // 350ms delay for page transition to finish before sliding up
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          _entranceController.forward();
        }
      });

      final shouldShow = ref
          .read(authProvider.notifier)
          .consumeSignedOutNotification();
      if (shouldShow) {
        AppNotification.show(
          context,
          message: 'Signed out successfully.',
          type: AppNotificationType.success,
        );
      }
    });
  }

  void _setupEntranceAnimation() {
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _entranceSlide =
        Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );

    _entranceFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOut),
    );
  }

  void _toggleMode(bool isLogin) {
    if (_isLogin == isLogin) return;

    setState(() {
      _isLogin = isLogin;
      _showFormContent = false;
    });

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _togglePositionIsLogin = isLogin;
        });
      }
    });

    Future.delayed(_resizeDuration, () {
      if (mounted) {
        setState(() {
          _showFormContent = true;
        });
        _entranceController.reset();
        _entranceController.forward();
      }
    });
  }

  @override
  void dispose() {
    _loginEmail.dispose();
    _loginPassword.dispose();
    _signupUserName.dispose();
    _signupEmail.dispose();
    _signupPassword.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (_loginFormKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();

    await ref
        .read(authProvider.notifier)
        .login(email: _loginEmail.text.trim(), password: _loginPassword.text);
  }

  Future<void> _submitSignup() async {
    if (_signupFormKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();

    final email = _signupEmail.text.trim();
    final password = _signupPassword.text;
    final authNotifier = ref.read(authProvider.notifier);
    final created = await authNotifier.register(
      userName: _signupUserName.text.trim(),
      email: email,
      password: password,
      userRole: _role,
    );
    if (!created || !mounted) return;

    _showAccountCreatedNotification(
      'Account created successfully. Signing you in...',
    );

    final signedIn = await authNotifier.login(
      email: email,
      password: password,
      minimumLoadingDuration: const Duration(milliseconds: 1500),
      clearErrorOnFailure: true,
    );
    if (!signedIn && mounted) {
      _showAccountCreatedNotification(
        'Account created successfully. Please sign in to continue.',
      );
      _loginEmail.text = email;
      _toggleMode(true);
    }
  }

  void _showAccountCreatedNotification(String message) {
    AppNotification.show(
      context,
      message: message,
      type: AppNotificationType.success,
      duration: const Duration(seconds: 4),
    );
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter an email address';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String _friendlyAuthError(Object? error, {required bool isLogin}) {
    if (error is! ApiException) {
      return 'Something went wrong. Please try again.';
    }

    final responseMessage = error.responseMessage;
    if (responseMessage != null) return responseMessage;

    switch (error.kind) {
      case ApiErrorKind.unauthorized:
        return isLogin
            ? 'Email or password is incorrect. Please try again.'
            : 'We could not verify your request. Please try again.';
      case ApiErrorKind.forbidden:
        return 'You do not have permission to complete this request.';
      case ApiErrorKind.notFound:
        return 'We could not find the requested account. Check your details and try again.';
      case ApiErrorKind.conflict:
        return 'An account with those details already exists.';
      case ApiErrorKind.unsupportedMedia:
        return 'We could not process those details. Please check them and try again.';
      case ApiErrorKind.network:
        return 'Could not connect. Check your internet connection and try again.';
      case ApiErrorKind.unknown:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Header ---
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColor.primary(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Quizzie',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColor.primary(context),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Classroom, Quizzes & live assessments',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColor.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // --- Sliding Toggle Switch ---
                  Container(
                    height: 52,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColor.primaryLight(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Stack(
                      children: [
                        AnimatedAlign(
                          alignment: _togglePositionIsLogin
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          duration: _toggleSlideDuration,
                          curve: Curves.easeInOutCubic,
                          child: FractionallySizedBox(
                            widthFactor: 0.5,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColor.cardBackground(context),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _toggleMode(true),
                                behavior: HitTestBehavior.opaque,
                                child: Center(
                                  child: AnimatedDefaultTextStyle(
                                    duration: _toggleSlideDuration,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: _togglePositionIsLogin
                                          ? AppColor.primary(context)
                                          : AppColor.textSecondary(context),
                                    ),
                                    child: const Text('Sign In'),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _toggleMode(false),
                                behavior: HitTestBehavior.opaque,
                                child: Center(
                                  child: AnimatedDefaultTextStyle(
                                    duration: _toggleSlideDuration,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: !_togglePositionIsLogin
                                          ? AppColor.primary(context)
                                          : AppColor.textSecondary(context),
                                    ),
                                    child: const Text('Create Account'),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // --- Animated Form Content ---
                  FadeTransition(
                    opacity: _entranceFade,
                    child: SlideTransition(
                      position: _entranceSlide,
                      child: AnimatedSize(
                        duration: _resizeDuration,
                        curve: Curves.easeInOutCubic,
                        alignment: Alignment.topCenter,
                        clipBehavior: Clip.hardEdge,
                        child: AnimatedOpacity(
                          opacity: _showFormContent ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 150),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            layoutBuilder: (currentChild, previousChildren) {
                              return Stack(
                                alignment: Alignment.topCenter,
                                children: [
                                  ?currentChild,
                                  ...previousChildren.map(
                                    (child) => Positioned.fill(
                                      child: OverflowBox(
                                        alignment: Alignment.topCenter,
                                        minHeight: 0,
                                        maxHeight: double.infinity,
                                        child: child,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                            transitionBuilder:
                                (Widget child, Animation<double> animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.05),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                            child: _isLogin
                                ? _buildLoginForm(auth)
                                : _buildSignupForm(auth, colors),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Login Form Widget ---
  Widget _buildLoginForm(AsyncValue<UserProfileModel?> auth) {
    return Form(
      key: _loginFormKey,
      child: Column(
        key: const ValueKey('LoginForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AuthField(
            label: 'Email Address',
            icon: Icons.alternate_email,
            controller: _loginEmail,
            keyboardType: TextInputType.emailAddress,
            validator: _validateEmail,
          ),
          const SizedBox(height: 20),
          _AuthField(
            label: 'Password',
            icon: Icons.lock_outline,
            controller: _loginPassword,
            obscure: !_showLoginPassword,
            validator: _validateRequired,
            trailing: IconButton(
              onPressed: () =>
                  setState(() => _showLoginPassword = !_showLoginPassword),
              icon: Icon(
                _showLoginPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColor.textSecondary(context),
              ),
            ),
          ),
          if (auth.hasError) ...[
            const SizedBox(height: 16),
            _AuthError(message: _friendlyAuthError(auth.error, isLogin: true)),
          ],
          const SizedBox(height: 32),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: auth.isLoading ? null : _submitLogin,
              style: _buttonStyle(),
              child: _buildButtonContent(auth.isLoading, 'Sign in to Quizzie'),
            ),
          ),
        ],
      ),
    );
  }

  // --- Signup Form Widget ---
  Widget _buildSignupForm(
    AsyncValue<UserProfileModel?> auth,
    ColorScheme colors,
  ) {
    return Form(
      key: _signupFormKey,
      child: Column(
        key: const ValueKey('SignupForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SignupField(
            label: 'Username',
            icon: Icons.person_outline,
            controller: _signupUserName,
            validator: _validateRequired,
          ),
          const SizedBox(height: 20),
          _SignupField(
            label: 'Email Address',
            icon: Icons.alternate_email,
            controller: _signupEmail,
            keyboardType: TextInputType.emailAddress,
            validator: _validateEmail,
          ),
          const SizedBox(height: 20),
          _SignupField(
            label: 'Password',
            hint: 'Min. 8 characters',
            icon: Icons.lock_outline,
            controller: _signupPassword,
            obscure: !_showSignupPassword,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a password';
              }
              if (value.length < 8) {
                return 'Password must be at least 8 characters';
              }
              return null;
            },
            trailing: IconButton(
              onPressed: () =>
                  setState(() => _showSignupPassword = !_showSignupPassword),
              icon: Icon(
                _showSignupPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColor.textSecondary(context),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Select Educational Role',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColor.foreground(context),
            ),
          ),
          const SizedBox(height: 12),
          _RoleTile(
            title: 'Student',
            badge: 'LEARNER',
            description: 'Join classes, practice offline, and participate in live quizzes.',
            icon: Icons.local_library_outlined,
            selected: _role == 'Student',
            onTap: () => setState(() => _role = 'Student'),
          ),
          const SizedBox(height: 12),
          _RoleTile(
            title: 'Tutor',
            badge: 'INSTRUCTOR',
            description:
                'Create classrooms, manage questions & view analytics.',
            icon: Icons.psychology_outlined,
            selected: _role == 'Tutor',
            onTap: () => setState(() => _role = 'Tutor'),
          ),
          if (auth.hasError) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _friendlyAuthError(auth.error, isLogin: false),
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ),
          ],
          const SizedBox(height: 32),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: auth.isLoading ? null : _submitSignup,
              style: _buttonStyle(),
              child: _buildButtonContent(
                auth.isLoading,
                'Create Quizzie Account',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Reusable Button Elements ---
  ButtonStyle _buttonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: AppColor.primary(context),
      foregroundColor: Colors.white,
      disabledBackgroundColor: AppColor.border(context),
      disabledForegroundColor: AppColor.textSecondary(context),
      animationDuration: const Duration(milliseconds: 250),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
    );
  }

  Widget _buildButtonContent(bool isLoading, String text) {
    if (isLoading) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.arrow_forward_rounded),
      ],
    );
  }
}

// --- Reusable Text Fields ---

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.label,
    required this.icon,
    required this.controller,
    this.keyboardType,
    this.obscure = false,
    this.trailing,
    this.validator,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? trailing;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColor.foreground(context),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          autocorrect: false,
          obscureText: obscure,
          validator: validator,
          style: TextStyle(color: AppColor.foreground(context)),
          decoration: _inputDecoration(context, icon, trailing),
        ),
      ],
    );
  }
}

class _SignupField extends StatelessWidget {
  const _SignupField({
    required this.label,
    required this.icon,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.obscure = false,
    this.trailing,
    this.validator,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? trailing;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColor.foreground(context),
              ),
            ),
            if (hint != null)
              Text(
                hint!,
                style: TextStyle(
                  color: AppColor.textSecondary(context),
                  fontSize: 12,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          autocorrect: false,
          obscureText: obscure,
          validator: validator,
          style: TextStyle(color: AppColor.foreground(context)),
          decoration: _inputDecoration(context, icon, trailing),
        ),
      ],
    );
  }
}

// Shared Input Decoration
InputDecoration _inputDecoration(
  BuildContext context,
  IconData icon,
  Widget? trailing,
) {
  return InputDecoration(
    prefixIcon: Icon(icon, color: AppColor.textSecondary(context)),
    suffixIcon: trailing,
    filled: true,
    fillColor: AppColor.cardBackground(context),
    contentPadding: const EdgeInsets.symmetric(vertical: 18),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColor.border(context)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColor.border(context)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColor.primary(context), width: 2),
    ),
  );
}

// --- Reusable Widgets ---

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.title,
    required this.badge,
    required this.description,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title, badge, description;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? AppColor.primaryLight(context)
              : AppColor.cardBackground(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColor.primary(context)
                : AppColor.border(context),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected
                    ? AppColor.primary(context)
                    : AppColor.primaryLight(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : AppColor.primary(context),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColor.foreground(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primaryLight(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColor.primary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColor.textSecondary(context),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            selected
                ? Icon(
                    Icons.check_circle,
                    color: AppColor.primary(context),
                    size: 24,
                  )
                : Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.border(context),
                        width: 2,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
